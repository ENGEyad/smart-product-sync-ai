import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../models/ai_template.dart';
import '../repositories/product_repository.dart';
import '../repositories/ai_template_repository.dart';
import '../services/google_drive_service.dart';
import '../services/excel_service.dart';
import '../services/ai_image_service.dart';
import '../services/ai_content_service.dart';
import '../services/sync_service.dart';
import '../services/config_service.dart';

// Provider for SharedPreferences
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

// Provider for ConfigService
final configServiceProvider = Provider<ConfigService>((ref) {
  throw UnimplementedError();
});

// Provider for ProductRepository
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return HiveProductRepository();
});

// Provider for AiTemplateRepository
final aiTemplateRepositoryProvider = Provider<AiTemplateRepository>((ref) {
  return HiveAiTemplateRepository();
});

// AsyncNotifier for AiTemplates
class AiTemplatesNotifier extends AsyncNotifier<List<AiTemplate>> {
  @override
  Future<List<AiTemplate>> build() async {
    final repository = ref.read(aiTemplateRepositoryProvider);
    await repository.init();
    return repository.getAllTemplates();
  }

  Future<void> addOrUpdateTemplate(AiTemplate template) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(aiTemplateRepositoryProvider);
      await repository.saveTemplate(template);
      final list = await repository.getAllTemplates();
      state = AsyncValue.data(list);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }

  Future<void> deleteTemplate(String id) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(aiTemplateRepositoryProvider);
      await repository.deleteTemplate(id);
      final list = await repository.getAllTemplates();
      state = AsyncValue.data(list);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }
}

final aiTemplatesProvider = AsyncNotifierProvider<AiTemplatesNotifier, List<AiTemplate>>(() {
  return AiTemplatesNotifier();
});

// AsyncNotifier for Products
class ProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  Future<List<Product>> build() async {
    final repository = ref.read(productRepositoryProvider);
    await repository.init();
    return repository.getAllProducts();
  }

  Future<void> addOrUpdateProduct(Product product) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(productRepositoryProvider);
      await repository.saveProduct(product);
      final list = await repository.getAllProducts();
      state = AsyncValue.data(list);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }

  Future<void> deleteProduct(String sku) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(productRepositoryProvider);
      await repository.deleteProduct(sku);
      final list = await repository.getAllProducts();
      state = AsyncValue.data(list);
    } catch (err, stack) {
      state = AsyncValue.error(err, stack);
    }
  }
}

final productsProvider = AsyncNotifierProvider<ProductsNotifier, List<Product>>(() {
  return ProductsNotifier();
});

// Single instances of our services
final googleDriveServiceProvider = ChangeNotifierProvider<GoogleDriveService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final configService = ref.watch(configServiceProvider);
  final service = GoogleDriveService(configService: configService);
  final clientId = prefs.getString('google_client_id') ?? '';
  service.configure(clientId: clientId);
  return service;
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final productRepository = ref.watch(productRepositoryProvider);
  final googleDriveService = ref.watch(googleDriveServiceProvider);
  return SyncService(
    productRepository: productRepository,
    googleDriveService: googleDriveService,
  );
});

final excelServiceProvider = ChangeNotifierProvider<ExcelService>((ref) {
  final excelService = ExcelService();
  final driveService = ref.watch(googleDriveServiceProvider);
  excelService.updateClient(driveService);
  return excelService;
});

final aiImageServiceProvider = ChangeNotifierProvider<AiImageService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final configService = ref.watch(configServiceProvider);
  final service = AiImageService(configService: configService);
  service.configure(
    key: prefs.getString('api_key_image') ?? '',
    provider: prefs.getString('ai_provider') ?? 'Gemini',
    enabled: prefs.getBool('image_gen_enabled') ?? true,
  );
  return service;
});

final aiContentServiceProvider = ChangeNotifierProvider<AiContentService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final configService = ref.watch(configServiceProvider);
  final service = AiContentService(configService: configService);
  service.configure(
    key: prefs.getString('api_key_content') ?? '',
    enabled: prefs.getBool('content_gen_enabled') ?? true,
  );
  return service;
});

// Sync State Class
class SyncState {
  final bool isSyncing;
  final String currentStepMessage;
  final bool? lastSyncSuccess;

  SyncState({
    required this.isSyncing,
    required this.currentStepMessage,
    this.lastSyncSuccess,
  });

  SyncState copyWith({
    bool? isSyncing,
    String? currentStepMessage,
    bool? lastSyncSuccess,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      currentStepMessage: currentStepMessage ?? this.currentStepMessage,
      lastSyncSuccess: lastSyncSuccess ?? this.lastSyncSuccess,
    );
  }
}

// Sync StateNotifier
class SyncNotifier extends StateNotifier<SyncState> {
  final Ref ref;

  SyncNotifier(this.ref) : super(SyncState(isSyncing: false, currentStepMessage: ''));

  Future<bool> runFullSync({
    required Product product,
    required String promptTemplate,
    required String sheetFileName,
    int imagesCount = 1,
  }) async {
    state = SyncState(isSyncing: true, currentStepMessage: 'حفظ المنتج محلياً...');

    final driveService = ref.read(googleDriveServiceProvider);
    final excelService = ref.read(excelServiceProvider);
    final aiImageService = ref.read(aiImageServiceProvider);
    final aiContentService = ref.read(aiContentServiceProvider);

    try {
      // 1. Save product locally first (to cover offline backup)
      Product currentProduct = product.copyWith(syncStatus: 'PENDING');
      await ref.read(productsProvider.notifier).addOrUpdateProduct(currentProduct);

      // Checking Google sign-in
      if (!driveService.isSignedIn) {
        state = SyncState(
          isSyncing: false,
          currentStepMessage: 'تنبيه: يجب تسجيل الدخول إلى Google Drive للمزامنة السحابية!',
          lastSyncSuccess: false,
        );
        currentProduct = currentProduct.copyWith(syncStatus: 'FAILED');
        await ref.read(productsProvider.notifier).addOrUpdateProduct(currentProduct);
        return false;
      }

      // 2. Generate marketing copy with AI
      if (aiContentService.isEnabled) {
        state = state.copyWith(currentStepMessage: 'توليد المحتوى التسويقي بالذكاء الاصطناعي...');
        currentProduct = await aiContentService.generateMarketingContent(currentProduct);
      }

      // 3. Process image with AI Template prompt
      List<String> editedImagePaths = [];
      if (aiImageService.isEnabled && currentProduct.originalImages.isNotEmpty) {
        state = state.copyWith(currentStepMessage: 'معالجة وتعديل الصور باستخدام الذكاء الاصطناعي...');
        for (String originalPath in currentProduct.originalImages) {
          for (int i = 0; i < imagesCount; i++) {
            state = state.copyWith(
              currentStepMessage: 'معالجة الصورة بالذكاء الاصطناعي (${i + 1} من $imagesCount)...',
            );
            final processedPath = await aiImageService.processProductImage(
              originalImagePath: originalPath,
              prompt: promptTemplate,
            );
            if (processedPath != null) {
              editedImagePaths.add(processedPath);
            }
          }
        }
        currentProduct = currentProduct.copyWith(editedImages: editedImagePaths);
      }

      // 4. Create primary folders in Google Drive and upload images via SyncService
      state = state.copyWith(currentStepMessage: 'جاري إنشاء المجلدات ورفع صور المنتج على Google Drive...');
      final syncService = ref.read(syncServiceProvider);
      currentProduct = await syncService.syncProduct(currentProduct);

      // 6. Write to unified Spreadsheet / Excel Table
      state = state.copyWith(currentStepMessage: 'تحديث وتدوين بيانات المنتج في ملف الـ Excel السحابي...');

      final sheetId = await excelService.createOrGetSpreadsheet(sheetFileName, driveService);
      if (sheetId == null) throw Exception('فشل الوصول أو إنشاء جدول البيانات السحابي');

      final skuSynced = await excelService.upsertProductRow(
        spreadsheetId: sheetId,
        product: currentProduct,
      );

      if (!skuSynced) throw Exception('فشل إضافة صف جديد لبيانات المنتج');

      // Success
      currentProduct = currentProduct.copyWith(syncStatus: 'SUCCESS');
      await ref.read(productsProvider.notifier).addOrUpdateProduct(currentProduct);

      state = SyncState(
        isSyncing: false,
        currentStepMessage: 'تمت المزامنة وحفظ البيانات بنجاح تام!',
        lastSyncSuccess: true,
      );
      return true;

    } catch (e) {
      debugPrint('Sync Process pipeline failed: $e');
      
      // Update syncStatus to FAILED
      Product errorProduct = product.copyWith(syncStatus: 'FAILED');
      await ref.read(productsProvider.notifier).addOrUpdateProduct(errorProduct);

      state = SyncState(
        isSyncing: false,
        currentStepMessage: 'خطأ مزامنة: ${e.toString()}',
        lastSyncSuccess: false,
      );
      return false;
    }
  }
}

final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  return SyncNotifier(ref);
});

// ─── Cloud Import (Feature 2) ────────────────────────────────────────────────

class CloudImportState {
  final bool isImporting;
  final String message;
  final int importedCount;
  final bool isComplete;
  final bool hasExistingData;
  final bool? success;

  CloudImportState({
    this.isImporting = false,
    this.message = '',
    this.importedCount = 0,
    this.isComplete = false,
    this.hasExistingData = false,
    this.success,
  });

  CloudImportState copyWith({
    bool? isImporting,
    String? message,
    int? importedCount,
    bool? isComplete,
    bool? hasExistingData,
    bool? success,
  }) {
    return CloudImportState(
      isImporting: isImporting ?? this.isImporting,
      message: message ?? this.message,
      importedCount: importedCount ?? this.importedCount,
      isComplete: isComplete ?? this.isComplete,
      hasExistingData: hasExistingData ?? this.hasExistingData,
      success: success ?? this.success,
    );
  }
}

class CloudImportNotifier extends StateNotifier<CloudImportState> {
  final Ref ref;

  CloudImportNotifier(this.ref) : super(CloudImportState());

  /// Main import flow: checks for existing data on Google Drive and imports it
  Future<void> importFromDrive() async {
    final driveService = ref.read(googleDriveServiceProvider);
    final excelService = ref.read(excelServiceProvider);
    final prefs = ref.read(sharedPreferencesProvider);

    if (!driveService.isSignedIn) {
      state = CloudImportState(
        isComplete: true,
        success: false,
        message: 'يجب تسجيل الدخول إلى Google Drive أولاً',
      );
      return;
    }

    state = CloudImportState(
      isImporting: true,
      message: 'جاري البحث عن مجلد "Product Manager" في Google Drive...',
    );

    try {
      // Step 1: Check for "Product Manager" folder
      final folderId = await driveService.getOrCreateFolder('Product Manager');
      if (folderId == null) {
        state = CloudImportState(
          isComplete: true,
          success: false,
          message: 'تعذر العثور على أو إنشاء مجلد "Product Manager"',
        );
        return;
      }

      // Step 2: Check for existing spreadsheet
      final sheetName = prefs.getString('sheet_name') ?? 'products.xlsx';
      state = state.copyWith(
        message: 'جاري البحث عن ملف "$sheetName" في السحاب...',
      );

      final existingSheetId = await driveService.findExistingSpreadsheet(
        sheetName,
        parentFolderId: folderId,
      );

      if (existingSheetId == null) {
        // No existing spreadsheet → create one
        state = state.copyWith(
          message: 'لا يوجد ملف بيانات سابق. جاري إنشاء ملف جديد...',
        );

        final newSheetId = await excelService.createOrGetSpreadsheet(sheetName, driveService);

        state = CloudImportState(
          isImporting: false,
          isComplete: true,
          hasExistingData: false,
          success: newSheetId != null,
          message: newSheetId != null
              ? 'تم إنشاء ملف بيانات جديد بنجاح! يمكنك البدء بإضافة المنتجات.'
              : 'تعذر إنشاء ملف البيانات.',
          importedCount: 0,
        );
        return;
      }

      // Step 3: Spreadsheet exists → read all products
      state = state.copyWith(
        message: 'تم العثور على ملف بيانات! جاري قراءة المنتجات...',
        hasExistingData: true,
      );

      final products = await excelService.readAllProducts(existingSheetId);

      if (products.isEmpty) {
        state = CloudImportState(
          isImporting: false,
          isComplete: true,
          hasExistingData: true,
          success: true,
          message: 'ملف البيانات موجود لكنه فارغ. يمكنك البدء بإضافة المنتجات.',
          importedCount: 0,
        );
        return;
      }

      // Step 4: Check for product image folders and enrich products
      state = state.copyWith(
        message: 'جاري استيراد ${products.length} منتج وفحص الصور...',
      );

      final productFolders = await driveService.listProductFolders(folderId);
      int importedCount = 0;

      for (final product in products) {
        state = state.copyWith(
          message: 'جاري استيراد المنتج: ${product.productName.isNotEmpty ? product.productName : product.sku} (${importedCount + 1}/${products.length})',
        );

        Product enrichedProduct = product;

        // Check if there's a matching SKU folder with images
        if (productFolders.containsKey(product.sku)) {
          final skuFolderId = productFolders[product.sku]!;
          final imageFiles = await driveService.listFilesInFolder(skuFolderId);

          if (imageFiles.isNotEmpty) {
            // If the product doesn't already have image URLs, populate from folder
            if (enrichedProduct.originalImages.isEmpty) {
              final imageUrls = imageFiles
                  .map((f) => f['webViewLink'] ?? '')
                  .where((url) => url.isNotEmpty)
                  .toList();
              enrichedProduct = enrichedProduct.copyWith(
                originalImages: imageUrls,
                driveFolderUrl: 'https://drive.google.com/drive/folders/$skuFolderId',
              );
            }
          }
        }

        // Mark as synced from cloud
        enrichedProduct = enrichedProduct.copyWith(syncStatus: 'SUCCESS');

        // Step 5: Save to local Hive repository
        await ref.read(productsProvider.notifier).addOrUpdateProduct(enrichedProduct);
        importedCount++;
      }

      // Step 6: Complete
      state = CloudImportState(
        isImporting: false,
        isComplete: true,
        hasExistingData: true,
        success: true,
        message: 'تم استيراد $importedCount منتج من السحاب بنجاح! 🎉',
        importedCount: importedCount,
      );

    } catch (e) {
      debugPrint('Cloud import failed: $e');
      state = CloudImportState(
        isImporting: false,
        isComplete: true,
        success: false,
        message: 'خطأ أثناء الاستيراد: ${e.toString()}',
      );
    }
  }

  /// Resets the import state
  void reset() {
    state = CloudImportState();
  }
}

final cloudImportProvider = StateNotifierProvider<CloudImportNotifier, CloudImportState>((ref) {
  return CloudImportNotifier(ref);
});
