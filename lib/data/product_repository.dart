
import 'package:sabzineh/data/database.dart';
import 'package:sabzineh/models/product.dart';

class ProductRepository {
  final AppDatabase _database = AppDatabase.instance;

  Future<List<Product>> getAll({
    String search = '',
    String category = 'همه',
  }) async {
    final rows = await _database.getProducts(
      search: search,
      category: category,
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<int> count() => _database.getProductCount();

  Future<double> stockValue() => _database.getStockValue();

  Future<List<Product>> lowStock() async {
    final rows = await _database.getLowStockProducts();
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> findByBarcode(String barcode) async {
    final row = await _database.getProductByBarcode(barcode);
    if (row == null) return null;
    return Product.fromMap(row);
  }

  Future<int> add(Product product) async {
    final barcode = product.barcode.trim();

    if (barcode.isNotEmpty) {
      final existing = await findByBarcode(barcode);
      if (existing != null) {
        throw Exception('این بارکد قبلاً ثبت شده است.');
      }
    }

    final now = DateTime.now();
    final prepared = product.copyWith(
      createdAt: now,
      updatedAt: now,
    );

    return _database.insertProduct(prepared.toMap());
  }

  Future<void> update(Product product) async {
    if (product.id == null) {
      throw Exception('شناسه کالا معتبر نیست.');
    }

    final barcode = product.barcode.trim();

    if (barcode.isNotEmpty) {
      final existing = await findByBarcode(barcode);
      if (existing != null && existing.id != product.id) {
        throw Exception('این بارکد برای کالای دیگری ثبت شده است.');
      }
    }

    final now = DateTime.now();
    final updated = product.copyWith(updatedAt: now);

    await _database.updateProduct(
      product.id!,
      updated.toMap()..remove('id')..remove('createdAt'),
    );
  }

  Future<void> delete(int id) async {
    await _database.deleteProduct(id);
  }
}
