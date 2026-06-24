import 'package:flutter/foundation.dart';
import '../models/product.dart';
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'google_drive_service.dart';

class ExcelService extends ChangeNotifier {
  sheets.SheetsApi? _sheetsApi;

  void updateClient(GoogleDriveService driveService) {
    // If the user logs in, we reuse the authenticated http client for Excel/Sheets API
    if (driveService.isSignedIn && driveService.currentUser != null) {
      driveService.currentUser!.authHeaders.then((headers) {
        final authClient = GoogleDriveAuthClient(headers);
        _sheetsApi = sheets.SheetsApi(authClient);
        notifyListeners();
      });
    } else {
      _sheetsApi = null;
      notifyListeners();
    }
  }

  /// Create/retrieve a new Google Sheet structure matching the requirement
  Future<String?> createOrGetSpreadsheet(String sheetName, GoogleDriveService driveService) async {
    final api = _sheetsApi;
    if (api == null) return null;

    try {
      // 1. Find or create parent folder
      final folderId = await driveService.getOrCreateFolder('Product Manager');
      if (folderId == null) return null;

      // 2. Search or create Google spreadsheet within 'Product Manager' folder
      final spreadsheetId = await driveService.getOrCreateSpreadsheet(sheetName, parentFolderId: folderId);
      if (spreadsheetId == null) return null;

      // 3. Verify if spreadsheet headers are already initialized
      try {
        final response = await api.spreadsheets.values.get(spreadsheetId, 'Sheet1!A1:AA1');
        if (response.values == null || response.values!.isEmpty) {
          final valueRange = sheets.ValueRange()
            ..values = [
              [
                'SKU', 'product_name', 'material', 'size', 'weight', 'color', 'features',
                'country_of_origin', 'price', 'notes', 'drive_folder_url', 'original_images_urls',
                'edited_images_urls', 'name_ar', 'name_en', 'description_ar', 'description_en',
                'short_description_ar', 'short_description_en', 'product_page_title_ar',
                'product_page_title_en', 'product_page_description_ar', 'product_page_description_en',
                'product_page_url', 'created_at', 'updated_at', 'sync_status'
              ]
            ];

          await api.spreadsheets.values.update(
            valueRange,
            spreadsheetId,
            'Sheet1!A1:AA1',
            valueInputOption: 'USER_ENTERED',
          );
        }
      } catch (sheetError) {
        debugPrint('Initializing spreadsheet template error (creating or sheet name is custom): $sheetError');
        // If Sheet1 does not exist, fall back to update A1:AA1 range directly on current default sheet
        final valueRange = sheets.ValueRange()
          ..values = [
            [
              'SKU', 'product_name', 'material', 'size', 'weight', 'color', 'features',
              'country_of_origin', 'price', 'notes', 'drive_folder_url', 'original_images_urls',
              'edited_images_urls', 'name_ar', 'name_en', 'description_ar', 'description_en',
              'short_description_ar', 'short_description_en', 'product_page_title_ar',
              'product_page_title_en', 'product_page_description_ar', 'product_page_description_en',
              'product_page_url', 'created_at', 'updated_at', 'sync_status'
            ]
          ];
        await api.spreadsheets.values.update(
          valueRange,
          spreadsheetId,
          'A1:AA1',
          valueInputOption: 'USER_ENTERED',
        );
      }

      return spreadsheetId;
    } catch (e) {
      debugPrint('Error creating sheet: $e');
      return null;
    }
  }

  /// Add or update a product row inside Google Sheets / Excel
  Future<bool> upsertProductRow({
    required String spreadsheetId,
    required Product product,
  }) async {
    final api = _sheetsApi;
    if (api == null) return false;

    try {
      // Read current rows to check if SKU already exists
      final response = await api.spreadsheets.values.get(spreadsheetId, 'Sheet1!A:A');
      int foundRowIndex = -1;
      
      if (response.values != null) {
        for (int i = 0; i < response.values!.length; i++) {
          if (response.values![i].isNotEmpty && response.values![i][0] == product.sku) {
            foundRowIndex = i + 1; // 1-indexed for Sheet APIs
            break;
          }
        }
      }

      final rowData = [
        product.sku,
        product.productName,
        product.material,
        product.size,
        product.weight,
        product.color,
        product.features,
        product.countryOfOrigin,
        product.price,
        product.notes,
        product.driveFolderUrl,
        product.originalImages.join(', '),
        product.editedImages.join(', '),
        product.nameAr,
        product.nameEn,
        product.descriptionAr,
        product.descriptionEn,
        product.shortDescriptionAr,
        product.shortDescriptionEn,
        product.productPageTitleAr,
        product.productPageTitleEn,
        product.productPageDescriptionAr,
        product.productPageDescriptionEn,
        product.productPageUrl,
        product.createdAt,
        product.updatedAt,
        product.syncStatus,
      ];

      final valueRange = sheets.ValueRange()..values = [rowData];

      if (foundRowIndex != -1) {
        // Update existing row
        await api.spreadsheets.values.update(
          valueRange,
          spreadsheetId,
          'Sheet1!A$foundRowIndex:AA$foundRowIndex',
          valueInputOption: 'USER_ENTERED',
        );
      } else {
        // Append as new row
        await api.spreadsheets.values.append(
          valueRange,
          spreadsheetId,
          'Sheet1!A:A',
          valueInputOption: 'USER_ENTERED',
        );
      }

      return true;
    } catch (e) {
      debugPrint('Error upserting sheet row: $e');
      return false;
    }
  }

  /// Reads all product rows from the spreadsheet and converts them to Product objects.
  /// Skips the header row (row 1) and any empty rows.
  Future<List<Product>> readAllProducts(String spreadsheetId) async {
    final api = _sheetsApi;
    if (api == null) return [];

    try {
      // Read all data from Sheet1 (columns A through AA)
      final response = await api.spreadsheets.values.get(
        spreadsheetId,
        'Sheet1!A:AA',
      );

      if (response.values == null || response.values!.length <= 1) {
        // No data rows (only header or empty)
        return [];
      }

      final rows = response.values!;
      final products = <Product>[];

      // Skip header row (index 0), iterate data rows
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.isEmpty) continue;

        // Helper to safely get a cell value by index
        String cell(int index) {
          if (index < row.length && row[index] != null) {
            return row[index].toString().trim();
          }
          return '';
        }

        final sku = cell(0);
        if (sku.isEmpty) continue; // Skip rows without SKU

        try {
          // Parse comma-separated image URLs back to lists
          List<String> parseImageList(String raw) {
            if (raw.isEmpty) return [];
            return raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
          }

          final product = Product(
            sku: sku,
            productName: cell(1),
            material: cell(2),
            size: cell(3),
            weight: cell(4),
            color: cell(5),
            features: cell(6),
            countryOfOrigin: cell(7),
            price: double.tryParse(cell(8)) ?? 0.0,
            notes: cell(9),
            driveFolderUrl: cell(10),
            originalImages: parseImageList(cell(11)),
            editedImages: parseImageList(cell(12)),
            nameAr: cell(13),
            nameEn: cell(14),
            descriptionAr: cell(15),
            descriptionEn: cell(16),
            shortDescriptionAr: cell(17),
            shortDescriptionEn: cell(18),
            productPageTitleAr: cell(19),
            productPageTitleEn: cell(20),
            productPageDescriptionAr: cell(21),
            productPageDescriptionEn: cell(22),
            productPageUrl: cell(23),
            createdAt: cell(24).isNotEmpty ? cell(24) : DateTime.now().toUtc().toIso8601String(),
            updatedAt: cell(25).isNotEmpty ? cell(25) : DateTime.now().toUtc().toIso8601String(),
            syncStatus: cell(26).isNotEmpty ? cell(26) : 'SUCCESS',
          );

          products.add(product);
        } catch (e) {
          debugPrint('Error parsing product row $i (SKU: $sku): $e');
          // Skip malformed rows
        }
      }

      return products;
    } catch (e) {
      debugPrint('Error reading all products from spreadsheet: $e');
      return [];
    }
  }
}
