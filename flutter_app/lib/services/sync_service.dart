import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';
import 'google_drive_service.dart';

/// Service coordinating between the local Hive repository and the remote Google Drive API.
/// It encapsulates product-specific directory setup and sequential image uploading.
class SyncService {
  final ProductRepository _productRepository;
  final GoogleDriveService _googleDriveService;

  SyncService({
    required ProductRepository productRepository,
    required GoogleDriveService googleDriveService,
  })  : _productRepository = productRepository,
        _googleDriveService = googleDriveService;

  /// Main entrypoint to fully synchronize a local product to Google Drive.
  /// It creates safety folds, uploads original/edited local files, and updates local Hive data.
  ///
  /// Image naming convention:
  ///   - Main image (index 0): "{sku}-0.jpg"
  ///   - Additional originals: "{sku}-1.jpg", "{sku}-2.jpg", ...
  ///   - AI-generated images continue the sequence: "{sku}-{N}.jpg"
  Future<Product> syncProduct(Product product) async {
    if (!_googleDriveService.isSignedIn) {
      throw Exception('Google Drive is not signed in.');
    }

    // Mark product as PENDING locally
    Product currentProduct = product.copyWith(syncStatus: 'PENDING');
    await _productRepository.saveProduct(currentProduct);

    try {
      // 1. Get or create the master 'Product Manager' folder
      final String? parentFolderId = await _googleDriveService.getOrCreateFolder('Product Manager');
      if (parentFolderId == null) {
        throw Exception('Failed to get or create remote root "Product Manager" directory');
      }

      // 2. Get or create the specific SKU product subdirectory inside the parent folder
      //    Folder name = SKU number
      final String? productFolderId = await _googleDriveService.getOrCreateFolder(
        currentProduct.sku,
        parentId: parentFolderId,
      );
      if (productFolderId == null) {
        throw Exception('Failed to get or create remote subdirectory for SKU: ${currentProduct.sku}');
      }

      final String driveFolderUrl = 'https://drive.google.com/drive/folders/$productFolderId';

      // 3. Upload Original Images with naming convention: {sku}-{index}.jpg
      int imageIndex = 0;
      final List<String> uploadedOriginalUrls = [];
      for (int i = 0; i < currentProduct.originalImages.length; i++) {
        final path = currentProduct.originalImages[i];
        if (path.startsWith('http://') || path.startsWith('https://')) {
          uploadedOriginalUrls.add(path); // Already a remote host URL
        } else {
          final file = File(path);
          if (await file.exists()) {
            final fileName = '${currentProduct.sku}-$imageIndex.jpg';
            final url = await _googleDriveService.uploadFile(
              file: file,
              fileName: fileName,
              parentFolderId: productFolderId,
            );
            if (url != null) {
              uploadedOriginalUrls.add(url);
            } else {
              throw Exception('Upload failed for original product image at index $imageIndex');
            }
            imageIndex++;
          } else {
            debugPrint('Local original image file not found on disk: $path');
          }
        }
      }

      // 4. Upload Edited/AI-Generated Images, continuing the index sequence
      final List<String> uploadedEditedUrls = [];
      for (int i = 0; i < currentProduct.editedImages.length; i++) {
        final path = currentProduct.editedImages[i];
        if (path.startsWith('http://') || path.startsWith('https://')) {
          uploadedEditedUrls.add(path); // Already a remote host URL
        } else {
          final file = File(path);
          if (await file.exists()) {
            final fileName = '${currentProduct.sku}-$imageIndex.jpg';
            final url = await _googleDriveService.uploadFile(
              file: file,
              fileName: fileName,
              parentFolderId: productFolderId,
            );
            if (url != null) {
              uploadedEditedUrls.add(url);
            } else {
              throw Exception('Upload failed for edited product image at index $imageIndex');
            }
            imageIndex++;
          } else {
            debugPrint('Local edited image file not found on disk: $path');
          }
        }
      }

      // 5. Build and save the synced product details
      final Product syncedProduct = currentProduct.copyWith(
        driveFolderUrl: driveFolderUrl,
        originalImages: uploadedOriginalUrls,
        editedImages: uploadedEditedUrls,
        syncStatus: 'SUCCESS',
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );

      await _productRepository.saveProduct(syncedProduct);
      return syncedProduct;

    } catch (e) {
      debugPrint('Automatic synchronization failed for SKU ${product.sku}: $e');
      
      // Update local storage to reflect the FAILED state
      final Product failedProduct = currentProduct.copyWith(
        syncStatus: 'FAILED',
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );
      await _productRepository.saveProduct(failedProduct);
      rethrow;
    }
  }

  /// Iterates and syncs all local products marked as PENDING or FAILED.
  Future<void> syncPendingProducts() async {
    if (!_googleDriveService.isSignedIn) {
      debugPrint('Skipping pending sync: Google Drive account is not signed in');
      return;
    }

    try {
      final List<Product> allProducts = await _productRepository.getAllProducts();
      final List<Product> pendingProducts = allProducts
          .where((p) => p.syncStatus == 'PENDING' || p.syncStatus == 'FAILED')
          .toList();

      for (final product in pendingProducts) {
        try {
          await syncProduct(product);
        } catch (e) {
          debugPrint('Unable to bulk sync SKU ${product.sku}: $e');
        }
      }
    } catch (e) {
      debugPrint('Failed to run batch synchronic operations: $e');
    }
  }
}
