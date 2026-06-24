import 'dart:convert';

class Product {
  final String sku;
  final String productName;
  final String material;
  final String size;
  final String weight;
  final String color;
  final String features;
  final String countryOfOrigin;
  final double price;
  final String notes;
  
  // Drives & Sync info
  final String driveFolderUrl;
  final List<String> originalImages;
  final List<String> editedImages;
  
  // AI Generated Content
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final String shortDescriptionAr;
  final String shortDescriptionEn;
  final String productPageTitleAr;
  final String productPageTitleEn;
  final String productPageDescriptionAr;
  final String productPageDescriptionEn;
  final String productPageUrl;
  
  // Metadata
  final String createdAt;
  final String updatedAt;
  final String syncStatus; // SUCCESS, PENDING, FAILED

  Product({
    required this.sku,
    required this.productName,
    required this.material,
    required this.size,
    required this.weight,
    required this.color,
    required this.features,
    required this.countryOfOrigin,
    required this.price,
    required this.notes,
    this.driveFolderUrl = '',
    required this.originalImages,
    required this.editedImages,
    this.nameAr = '',
    this.nameEn = '',
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.shortDescriptionAr = '',
    this.shortDescriptionEn = '',
    this.productPageTitleAr = '',
    this.productPageTitleEn = '',
    this.productPageDescriptionAr = '',
    this.productPageDescriptionEn = '',
    this.productPageUrl = '',
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'PENDING',
  });

  Map<String, dynamic> toMap() {
    return {
      'sku': sku,
      'product_name': productName,
      'material': material,
      'size': size,
      'weight': weight,
      'color': color,
      'features': features,
      'country_of_origin': countryOfOrigin,
      'price': price,
      'notes': notes,
      'drive_folder_url': driveFolderUrl,
      'original_images': jsonEncode(originalImages),
      'edited_images': jsonEncode(editedImages),
      'name_ar': nameAr,
      'name_en': nameEn,
      'description_ar': descriptionAr,
      'description_en': descriptionEn,
      'short_description_ar': shortDescriptionAr,
      'short_description_en': shortDescriptionEn,
      'product_page_title_ar': productPageTitleAr,
      'product_page_title_en': productPageTitleEn,
      'product_page_description_ar': productPageDescriptionAr,
      'product_page_description_en': productPageDescriptionEn,
      'product_page_url': productPageUrl,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    List<String> listFromField(dynamic field) {
      if (field == null) return [];
      try {
        if (field is String) {
          final decoded = jsonDecode(field);
          if (decoded is List) return decoded.map((e) => e.toString()).toList();
        } else if (field is List) {
          return field.map((e) => e.toString()).toList();
        }
      } catch (_) {}
      return [];
    }

    return Product(
      sku: map['sku'] ?? '',
      productName: map['product_name'] ?? '',
      material: map['material'] ?? '',
      size: map['size'] ?? '',
      weight: map['weight'] ?? '',
      color: map['color'] ?? '',
      features: map['features'] ?? '',
      countryOfOrigin: map['country_of_origin'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'] ?? '',
      driveFolderUrl: map['drive_folder_url'] ?? '',
      originalImages: listFromField(map['original_images']),
      editedImages: listFromField(map['edited_images']),
      nameAr: map['name_ar'] ?? '',
      nameEn: map['name_en'] ?? '',
      descriptionAr: map['description_ar'] ?? '',
      descriptionEn: map['description_en'] ?? '',
      shortDescriptionAr: map['short_description_ar'] ?? '',
      shortDescriptionEn: map['short_description_en'] ?? '',
      productPageTitleAr: map['product_page_title_ar'] ?? '',
      productPageTitleEn: map['product_page_title_en'] ?? '',
      productPageDescriptionAr: map['product_page_description_ar'] ?? '',
      productPageDescriptionEn: map['product_page_description_en'] ?? '',
      productPageUrl: map['product_page_url'] ?? '',
      createdAt: map['created_at'] ?? '',
      updatedAt: map['updated_at'] ?? '',
      syncStatus: map['sync_status'] ?? 'PENDING',
    );
  }

  Product copyWith({
    String? sku,
    String? productName,
    String? material,
    String? size,
    String? weight,
    String? color,
    String? features,
    String? countryOfOrigin,
    double? price,
    String? notes,
    String? driveFolderUrl,
    List<String>? originalImages,
    List<String>? editedImages,
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    String? shortDescriptionAr,
    String? shortDescriptionEn,
    String? productPageTitleAr,
    String? productPageTitleEn,
    String? productPageDescriptionAr,
    String? productPageDescriptionEn,
    String? productPageUrl,
    String? createdAt,
    String? updatedAt,
    String? syncStatus,
  }) {
    return Product(
      sku: sku ?? this.sku,
      productName: productName ?? this.productName,
      material: material ?? this.material,
      size: size ?? this.size,
      weight: weight ?? this.weight,
      color: color ?? this.color,
      features: features ?? this.features,
      countryOfOrigin: countryOfOrigin ?? this.countryOfOrigin,
      price: price ?? this.price,
      notes: notes ?? this.notes,
      driveFolderUrl: driveFolderUrl ?? this.driveFolderUrl,
      originalImages: originalImages ?? this.originalImages,
      editedImages: editedImages ?? this.editedImages,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      shortDescriptionAr: shortDescriptionAr ?? this.shortDescriptionAr,
      shortDescriptionEn: shortDescriptionEn ?? this.shortDescriptionEn,
      productPageTitleAr: productPageTitleAr ?? this.productPageTitleAr,
      productPageTitleEn: productPageTitleEn ?? this.productPageTitleEn,
      productPageDescriptionAr: productPageDescriptionAr ?? this.productPageDescriptionAr,
      productPageDescriptionEn: productPageDescriptionEn ?? this.productPageDescriptionEn,
      productPageUrl: productPageUrl ?? this.productPageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
