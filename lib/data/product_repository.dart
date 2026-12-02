
import '../models/product.dart';
import 'database.dart';

class ProductRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Product>> getAll({
    String search = '',
    String? category,
  }) async {
    final rows = await _db.getProducts(
      search: search,
      category: category,
    );

    return rows.map((row) => Product.fromMap(row)).toList();
  }

  Future<int> count() {
    return _db.getProductCount();
  }

  Future<int> stockValue() {
    return _db.getStockValue();
  }

  Future<List<Product>> lowStock() async {
    final rows = await _db.getLowStockProducts();
    return rows.map((row) => Product.fromMap(row)).toList();
  }

  Future<Product?> findByBarcode(String barcode) async {
    final normalized = barcode.trim();
    if (normalized.isEmpty) return null;

    final row = await _db.getProductByBarcode(normalized);
    if (row == null) return null;

    return Product.fromMap(row);
  }

  Future<int> add(Product product) async {
    final barcode = product.barcode.trim();

    if (barcode.isNotEmpty) {
      final existing = await findByBarcode(barcode);
      if (existing != null) {
        throw Exception('این بارکد قبلاً برای کالای دیگری ثبت شده است.');
      }
    }

    final now = DateTime.now();

    final newProduct = product.copyWith(
      createdAt: now,
      updatedAt: now,
    );

    return _db.insertProduct(newProduct.toMap());
  }

  Future<int> update(Product product) async {
    if (product.id == null) {
      throw Exception('شناسه کالا برای ویرایش مشخص نیست.');
    }

    final barcode = product.barcode.trim();

    if (barcode.isNotEmpty) {
      final existing = await findByBarcode(barcode);
      if (existing != null && existing.id != product.id) {
        throw Exception('این بارکد قبلاً برای کالای دیگری ثبت شده است.');
      }
    }

    final oldProduct = await _db.getProductById(product.id!);

    if (oldProduct == null) {
      throw Exception('کالا در دیتابیس پیدا نشد.');
    }

    final oldCreatedAt = DateTime.tryParse(
      oldProduct['createdAt'] as String? ?? '',
    ) ?? product.createdAt;

    final updated = product.copyWith(
      createdAt: oldCreatedAt,
      updatedAt: DateTime.now(),
    );

    final data = updated.toMap()
      ..remove('id')
      ..remove('createdAt');

    return _db.updateProduct(product.id!, data);
  }

  Future<int> delete(int id) {
    return _db.deleteProduct(id);
  }

  Future<List<Map<String, dynamic>>> getPriceHistory(int productId) {
    return _db.getPriceHistory(productId);
  }

  Future<String?> getSetting(String key) {
    return _db.getSetting(key);
  }

  Future<void> setSetting(String key, String value) {
    return _db.setSetting(key, value);
  }
}
