import 'package:hive/hive.dart';
import 'product.dart';

class ProductAdapter extends TypeAdapter<Product> {
  @override
  final int typeId = 0;

  @override
  Product read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Product(
      sku: fields[0] as String? ?? '',
      productName: fields[1] as String? ?? '',
      material: fields[2] as String? ?? '',
      size: fields[3] as String? ?? '',
      weight: fields[4] as String? ?? '',
      color: fields[5] as String? ?? '',
      features: fields[6] as String? ?? '',
      countryOfOrigin: fields[7] as String? ?? '',
      price: (fields[8] as num?)?.toDouble() ?? 0.0,
      notes: fields[9] as String? ?? '',
      driveFolderUrl: fields[10] as String? ?? '',
      originalImages: (fields[11] as List?)?.cast<String>() ?? [],
      editedImages: (fields[12] as List?)?.cast<String>() ?? [],
      nameAr: fields[13] as String? ?? '',
      nameEn: fields[14] as String? ?? '',
      descriptionAr: fields[15] as String? ?? '',
      descriptionEn: fields[16] as String? ?? '',
      shortDescriptionAr: fields[17] as String? ?? '',
      shortDescriptionEn: fields[18] as String? ?? '',
      productPageTitleAr: fields[19] as String? ?? '',
      productPageTitleEn: fields[20] as String? ?? '',
      productPageDescriptionAr: fields[21] as String? ?? '',
      productPageDescriptionEn: fields[22] as String? ?? '',
      productPageUrl: fields[23] as String? ?? '',
      createdAt: fields[24] as String? ?? '',
      updatedAt: fields[25] as String? ?? '',
      syncStatus: fields[26] as String? ?? 'PENDING',
    );
  }

  @override
  void write(BinaryWriter writer, Product obj) {
    writer.writeByte(27);
    
    writer.writeByte(0);
    writer.write(obj.sku);
    
    writer.writeByte(1);
    writer.write(obj.productName);
    
    writer.writeByte(2);
    writer.write(obj.material);
    
    writer.writeByte(3);
    writer.write(obj.size);
    
    writer.writeByte(4);
    writer.write(obj.weight);
    
    writer.writeByte(5);
    writer.write(obj.color);
    
    writer.writeByte(6);
    writer.write(obj.features);
    
    writer.writeByte(7);
    writer.write(obj.countryOfOrigin);
    
    writer.writeByte(8);
    writer.write(obj.price);
    
    writer.writeByte(9);
    writer.write(obj.notes);
    
    writer.writeByte(10);
    writer.write(obj.driveFolderUrl);
    
    writer.writeByte(11);
    writer.write(obj.originalImages);
    
    writer.writeByte(12);
    writer.write(obj.editedImages);
    
    writer.writeByte(13);
    writer.write(obj.nameAr);
    
    writer.writeByte(14);
    writer.write(obj.nameEn);
    
    writer.writeByte(15);
    writer.write(obj.descriptionAr);
    
    writer.writeByte(16);
    writer.write(obj.descriptionEn);
    
    writer.writeByte(17);
    writer.write(obj.shortDescriptionAr);
    
    writer.writeByte(18);
    writer.write(obj.shortDescriptionEn);
    
    writer.writeByte(19);
    writer.write(obj.productPageTitleAr);
    
    writer.writeByte(20);
    writer.write(obj.productPageTitleEn);
    
    writer.writeByte(21);
    writer.write(obj.productPageDescriptionAr);
    
    writer.writeByte(22);
    writer.write(obj.productPageDescriptionEn);
    
    writer.writeByte(23);
    writer.write(obj.productPageUrl);
    
    writer.writeByte(24);
    writer.write(obj.createdAt);
    
    writer.writeByte(25);
    writer.write(obj.updatedAt);
    
    writer.writeByte(26);
    writer.write(obj.syncStatus);
  }
}
