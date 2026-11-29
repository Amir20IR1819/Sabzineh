
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as path;

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const databaseVersion = 1;
  static const databaseFileName = 'sabzineh.db';

  Database? _database;
  Future<Database>? _opening;

  Future<Database> get database async {
    if (_database != null) return _database!;

    if (_opening != null) return _opening!;

    _opening = _openDatabase();

    try {
      _database = await _opening!;
      return _database!;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _openDatabase() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final folder = await getDatabasesPath();
    final file = path.join(folder, databaseFileName);

    return openDatabase(
      file,
      version: databaseVersion,
      onCreate: _createDatabase,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        barcode TEXT UNIQUE,
        category TEXT NOT NULL DEFAULT 'عمومی',
        unit TEXT NOT NULL DEFAULT 'عدد',
        price INTEGER NOT NULL DEFAULT 0,
        packPrice INTEGER NOT NULL DEFAULT 0,
        packCount INTEGER NOT NULL DEFAULT 1,
        purchasePrice INTEGER NOT NULL DEFAULT 0,
        stock REAL NOT NULL DEFAULT 0,
        minStock REAL NOT NULL DEFAULT 0,
        isWeighted INTEGER NOT NULL DEFAULT 0,
        isActive INTEGER NOT NULL DEFAULT 1,
        imagePath TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE price_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        oldPrice INTEGER NOT NULL,
        newPrice INTEGER NOT NULL,
        changedAt TEXT NOT NULL,
        changedBy TEXT NOT NULL DEFAULT '',
        FOREIGN KEY(productId) REFERENCES products(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_products_name
      ON products(name)
    ''');

    await db.execute('''
      CREATE INDEX idx_products_barcode
      ON products(barcode)
    ''');

    await db.execute('''
      CREATE INDEX idx_products_category
      ON products(category)
    ''');

    await db.insert('settings', {
      'key': 'store_name',
      'value': 'سبزینه',
    });

    await db.insert('settings', {
      'key': 'currency',
      'value': 'تومان',
    });

    await db.insert('settings', {
      'key': 'date_type',
      'value': 'jalali',
    });
  }

  Future<int> insertProduct(Map<String, Object?> values) async {
    final db = await database;
    return db.insert('products', values);
  }

  Future<int> updateProduct(
    int id,
    Map<String, Object?> values,
  ) async {
    final db = await database;
    return db.update(
      'products',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, Object?>>> getProducts({
    String search = '',
    String category = 'همه',
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    if (search.trim().isNotEmpty) {
      conditions.add('(name LIKE ? OR barcode LIKE ?)');
      args.add('%${search.trim()}%');
      args.add('%${search.trim()}%');
    }

    if (category != 'همه') {
      conditions.add('category = ?');
      args.add(category);
    }

    return db.query(
      'products',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, Object?>?> getProductByBarcode(
    String barcode,
  ) async {
    final db = await database;

    final result = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode.trim()],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first;
  }

  Future<int> getProductCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM products',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<double> getStockValue() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(stock * purchasePrice), 0) AS total
      FROM products
      WHERE isActive = 1
    ''');

    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<List<Map<String, Object?>>> getLowStockProducts() async {
    final db = await database;
    return db.query(
      'products',
      where: 'isActive = 1 AND minStock > 0 AND stock <= minStock',
      orderBy: 'stock ASC',
    );
  }

  Future<String> getSetting(
    String key, {
    String defaultValue = '',
  }) async {
    final db = await database;

    final result = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );

    if (result.isEmpty) return defaultValue;
    return result.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;

    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}
