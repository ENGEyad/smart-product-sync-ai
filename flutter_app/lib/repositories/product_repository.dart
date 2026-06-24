import 'package:hive_flutter/hive_flutter.dart';
import '../models/product.dart';
import '../models/product_adapter.dart';

/// Abstract class defining the contract for Product data operations.
abstract class ProductRepository {
  Future<void> init();
  Future<List<Product>> getAllProducts();
  Future<Product?> getProductBySku(String sku);
  Future<void> saveProduct(Product product);
  Future<void> deleteProduct(String sku);
}

/// A concrete implementation of [ProductRepository] using Hive database.
class HiveProductRepository implements ProductRepository {
  Box<Product>? _box;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ProductAdapter());
    }
    _box = await Hive.openBox<Product>('products_box');
    _initialized = true;
  }

  @override
  Future<List<Product>> getAllProducts() async {
    await init();
    final box = _box;
    if (box == null) return [];
    
    final list = box.values.toList();
    // Sort products by creation date descending (newest first)
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Product?> getProductBySku(String sku) async {
    await init();
    return _box?.get(sku);
  }

  @override
  Future<void> saveProduct(Product product) async {
    await init();
    await _box?.put(product.sku, product);
  }

  @override
  Future<void> deleteProduct(String sku) async {
    await init();
    await _box?.delete(sku);
  }
}
