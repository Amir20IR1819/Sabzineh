
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, 'sabzineh.db');

    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            barcode TEXT UNIQUE,
            category TEXT NOT NULL DEFAULT '',
            unit TEXT NOT NULL DEFAULT 'عدد',
            price INTEGER NOT NULL DEFAULT 0,
            packPrice INTEGER NOT NULL DEFAULT 0,
            packCount INTEGER NOT NULL DEFAULT 1,
            stock REAL NOT NULL DEFAULT 0,
            createdAt TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await database.insert('settings', {
          'key': 'store_name',
          'value': 'سبزینه',
        });
      },
    );

    return _db!;
  }

  Future<List<Map<String, Object?>>> getProducts() async {
    final database = await db;
    return database.query('products', orderBy: 'name COLLATE NOCASE ASC');
  }

  Future<int> addProduct(Map<String, Object?> product) async {
    final database = await db;
    return database.insert(
      'products',
      product,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> updateProduct(int id, Map<String, Object?> product) async {
    final database = await db;
    return database.update(
      'products',
      product,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final database = await db;
    return database.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, Object?>?> findByBarcode(String barcode) async {
    final database = await db;
    final result = await database.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first;
  }

  Future<int> productCount() async {
    final database = await db;
    final result = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM products',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
