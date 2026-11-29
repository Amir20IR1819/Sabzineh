
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, 'sabzineh.db');

    _database = await openDatabase(
      fullPath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
      },
    );

    return _database!;
  }

  Future<void> _createTables(Database db) async {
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
        key TEXT PRIMARY KEY,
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
        FOREIGN KEY(productId) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_products_name ON products(name)',
    );

    await db.execute(
      'CREATE INDEX idx_products_barcode ON products(barcode)',
    );

    await db.execute(
      'CREATE INDEX idx_products_category ON products(category)',
    );

    await db.execute(
      'CREATE INDEX idx_price_history_product ON price_history(productId)',
    );

    await db.insert('settings', {
      'key': 'store_name',
      'value': 'سبزینه',
    });

    await db.insert('settings', {
      'key': 'currency',
      'value': 'تومان',
    });

    await db.insert('settings', {
      'key': 'owner_name',
      'value': '',
    });

    await db.insert('settings', {
      'key': 'backup_enabled',
      'value': '1',
    });
  }

  // ---------------- PRODUCTS ----------------

  Future<int> insertProduct(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert(
      'products',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> updateProduct(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final oldProduct = await getProductById(id);

    final result = await db.update(
      'products',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result > 0 && oldProduct != null) {
      final oldPrice = oldProduct['price'] as int? ?? 0;
      final newPrice = data['price'] as int? ?? oldPrice;

      if (oldPrice != newPrice) {
        await db.insert('price_history', {
          'productId': id,
          'oldPrice': oldPrice,
          'newPrice': newPrice,
          'changedAt': DateTime.now().toIso8601String(),
          'changedBy': '',
        });
      }
    }

    return result;
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;

    return db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getProducts({
    String search = '',
    String? category,
    bool activeOnly = true,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final args = <dynamic>[];

    if (activeOnly) {
      conditions.add('isActive = 1');
    }

    if (search.trim().isNotEmpty) {
      conditions.add('(name LIKE ? OR barcode LIKE ?)');
      args.add('%${search.trim()}%');
      args.add('%${search.trim()}%');
    }

    if (category != null && category.trim().isNotEmpty) {
      conditions.add('category = ?');
      args.add(category);
    }

    final whereClause =
        conditions.isEmpty ? null : conditions.join(' AND ');

    return db.query(
      'products',
      where: whereClause,
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;

    final result = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first;
  }

  Future<Map<String, dynamic>?> getProductByBarcode(
    String barcode,
  ) async {
    final db = await database;

    final result = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first;
  }

  Future<int> getProductCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM products WHERE isActive = 1',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getStockValue() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(price * stock), 0) AS total
      FROM products
      WHERE isActive = 1
    ''');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getLowStockProducts() async {
    final db = await database;

    return db.query(
      'products',
      where: 'isActive = 1 AND stock <= minStock',
      orderBy: 'stock ASC',
    );
  }

  // ---------------- PRICE HISTORY ----------------

  Future<List<Map<String, dynamic>>> getPriceHistory(
    int productId,
  ) async {
    final db = await database;

    return db.query(
      'price_history',
      where: 'productId = ?',
      whereArgs: [productId],
      orderBy: 'changedAt DESC',
    );
  }

  // ---------------- SETTINGS ----------------

  Future<String?> getSetting(String key) async {
    final db = await database;

    final result = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;

    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, String>> getAllSettings() async {
    final db = await database;
    final rows = await db.query('settings');

    return {
      for (final row in rows)
        row['key'] as String: row['value'] as String,
    };
  }

  // ---------------- DATABASE UTILS ----------------

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
