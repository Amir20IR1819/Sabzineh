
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

    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = join(await getDatabasesPath(), 'sabzineh.db');

    _database = await openDatabase(
      dbPath,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createBaseTables(db);
        await _createCustomerTables(db);
        await _createExpenseTable(db);
        await _createSupplierTables(db);
        await _createDefaultSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createCustomerTables(db);
        if (oldVersion < 3) await _createExpenseTable(db);
        if (oldVersion < 4) await _createSupplierTables(db);
      },
    );

    return _database!;
  }

  // =========================================================
  // TABLES
  // =========================================================

  Future<void> _createBaseTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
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
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS price_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        oldPrice INTEGER NOT NULL,
        newPrice INTEGER NOT NULL,
        changedAt TEXT NOT NULL,
        changedBy TEXT NOT NULL DEFAULT '',
        FOREIGN KEY(productId) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoiceNumber TEXT NOT NULL UNIQUE,
        customerName TEXT,
        subtotal INTEGER NOT NULL DEFAULT 0,
        discount INTEGER NOT NULL DEFAULT 0,
        total INTEGER NOT NULL DEFAULT 0,
        paid INTEGER NOT NULL DEFAULT 0,
        paymentMethod TEXT NOT NULL DEFAULT 'cash',
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        saleId INTEGER NOT NULL,
        productId INTEGER,
        productName TEXT NOT NULL,
        unit TEXT NOT NULL DEFAULT 'عدد',
        quantity REAL NOT NULL DEFAULT 0,
        unitPrice INTEGER NOT NULL DEFAULT 0,
        discount INTEGER NOT NULL DEFAULT 0,
        isWeighted INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(saleId) REFERENCES sales(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_name ON products(name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_products_category ON products(category)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_price_history_product ON price_history(productId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_sales_date ON sales(createdAt)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_sale_items_sale ON sale_items(saleId)');
  }

  Future<void> _createCustomerTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        notes TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS customer_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customerId INTEGER NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        dueDate TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY(customerId) REFERENCES customers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_customers_name ON customers(name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers(phone)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_customer_transactions_customer ON customer_transactions(customerId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_customer_transactions_date ON customer_transactions(createdAt)');
  }

  Future<void> _createExpenseTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'سایر',
        amount INTEGER NOT NULL,
        expenseDate TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(expenseDate)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses(category)');
  }

  Future<void> _createSupplierTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        notes TEXT,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS supplier_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplierId INTEGER NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        dueDate TEXT,
        paymentMethod TEXT NOT NULL DEFAULT 'cash',
        chequeNumber TEXT,
        chequeBank TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY(supplierId) REFERENCES suppliers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_suppliers_name ON suppliers(name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_suppliers_phone ON suppliers(phone)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_supplier_transactions_supplier ON supplier_transactions(supplierId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_supplier_transactions_date ON supplier_transactions(createdAt)');
  }

  Future<void> _createDefaultSettings(Database db) async {
    final defaults = <String, String>{
      'store_name': 'سبزینه',
      'currency': 'تومان',
      'owner_name': '',
      'backup_enabled': '1',
    };

    for (final entry in defaults.entries) {
      await db.insert(
        'settings',
        {'key': entry.key, 'value': entry.value},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  // =========================================================
  // PRODUCTS
  // =========================================================

  Future<int> insertProduct(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('products', data);
  }

  Future<int> updateProduct(int id, Map<String, dynamic> data) async {
    final db = await database;
    final old = await getProductById(id);

    final result = await db.update(
      'products',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result > 0 && old != null) {
      final oldPrice = (old['price'] as num?)?.toInt() ?? 0;
      final newPrice = (data['price'] as num?)?.toInt() ?? oldPrice;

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
    return db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getProducts({
    String search = '',
    String? category,
    bool activeOnly = true,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (activeOnly) conditions.add('isActive = 1');

    if (search.trim().isNotEmpty) {
      conditions.add('(name LIKE ? OR barcode LIKE ?)');
      args.add('%${search.trim()}%');
      args.add('%${search.trim()}%');
    }

    if (category != null && category.trim().isNotEmpty) {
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

  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;
    final rows = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>?> getProductByBarcode(String barcode) async {
    final db = await database;
    final rows = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> getProductCount() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM products WHERE isActive = 1',
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<int> getStockValue() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT ROUND(COALESCE(SUM(purchasePrice * stock), 0)) AS total
      FROM products WHERE isActive = 1
    ''');
    return (rows.first['total'] as num?)?.round() ?? 0;
  }

  Future<List<Map<String, dynamic>>> getLowStockProducts() async {
    final db = await database;
    return db.query(
      'products',
      where: 'isActive = 1 AND stock <= minStock',
      orderBy: 'stock ASC',
    );
  }

  // =========================================================
  // PRICE HISTORY
  // =========================================================

  Future<List<Map<String, dynamic>>> getPriceHistory(int productId) async {
    final db = await database;
    return db.query(
      'price_history',
      where: 'productId = ?',
      whereArgs: [productId],
      orderBy: 'changedAt DESC',
    );
  }

  // =========================================================
  // SETTINGS
  // =========================================================

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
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
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  // =========================================================
  // SALES
  // =========================================================

  Future<int> insertSale(
    Map<String, dynamic> sale,
    List<Map<String, dynamic>> items,
  ) async {
    final db = await database;

    return db.transaction((txn) async {
      final saleId = await txn.insert('sales', sale);

      for (final item in items) {
        final itemData = Map<String, dynamic>.from(item);
        itemData['saleId'] = saleId;
        itemData.remove('id');
        await txn.insert('sale_items', itemData);

        final productId = item['productId'];
        final quantity = (item['quantity'] as num?)?.toDouble() ?? 0;

        if (productId != null && quantity > 0) {
          await txn.rawUpdate(
            'UPDATE products SET stock = stock - ?, updatedAt = ? WHERE id = ?',
            [quantity, DateTime.now().toIso8601String(), productId],
          );
        }
      }

      return saleId;
    });
  }

  Future<List<Map<String, dynamic>>> getSales({
    String search = '',
    int limit = 500,
  }) async {
    final db = await database;

    if (search.trim().isEmpty) {
      return db.query('sales', orderBy: 'createdAt DESC', limit: limit);
    }

    return db.query(
      'sales',
      where: 'invoiceNumber LIKE ? OR customerName LIKE ?',
      whereArgs: ['%${search.trim()}%', '%${search.trim()}%'],
      orderBy: 'createdAt DESC',
      limit: limit,
    );
  }

  Future<Map<String, dynamic>?> getSaleById(int id) async {
    final db = await database;
    final rows = await db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    final db = await database;
    return db.query(
      'sale_items',
      where: 'saleId = ?',
      whereArgs: [saleId],
      orderBy: 'id ASC',
    );
  }

  Future<int> getSalesTotalToday() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) AS total FROM sales WHERE createdAt LIKE ?',
      ['$today%'],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<int> getSalesCountToday() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM sales WHERE createdAt LIKE ?',
      ['$today%'],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  // =========================================================
  // CUSTOMERS
  // =========================================================

  Future<int> insertCustomer(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('customers', data);
  }

  Future<int> updateCustomer(int id, Map<String, dynamic> data) async {
    final db = await database;
    return db.update('customers', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    return db.update(
      'customers',
      {'isActive': 0, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomers({String search = ''}) async {
    final db = await database;

    if (search.trim().isEmpty) {
      return db.query(
        'customers',
        where: 'isActive = 1',
        orderBy: 'name COLLATE NOCASE ASC',
      );
    }

    return db.query(
      'customers',
      where: 'isActive = 1 AND (name LIKE ? OR phone LIKE ?)',
      whereArgs: ['%${search.trim()}%', '%${search.trim()}%'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> getCustomerById(int id) async {
    final db = await database;
    final rows = await db.query(
      'customers',
      where: 'id = ? AND isActive = 1',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getCustomerTransactions(int customerId) async {
    final db = await database;
    return db.query(
      'customer_transactions',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'createdAt DESC, id DESC',
    );
  }

  Future<int> addCustomerTransaction(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('customer_transactions', data);
  }

  Future<int> getCustomerBalance(int customerId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(
        CASE
          WHEN type = 'debt' THEN amount
          WHEN type = 'payment' THEN -amount
          ELSE 0
        END
      ), 0) AS balance
      FROM customer_transactions WHERE customerId = ?
    ''', [customerId]);
    return (rows.first['balance'] as num?)?.toInt() ?? 0;
  }

  Future<List<Map<String, dynamic>>> getCustomersWithBalances() async {
    final db = await database;
    return db.rawQuery('''
      SELECT c.*, COALESCE(SUM(
        CASE
          WHEN t.type = 'debt' THEN t.amount
          WHEN t.type = 'payment' THEN -t.amount
          ELSE 0
        END
      ), 0) AS balance
      FROM customers c
      LEFT JOIN customer_transactions t ON t.customerId = c.id
      WHERE c.isActive = 1
      GROUP BY c.id
      ORDER BY c.name COLLATE NOCASE ASC
    ''');
  }

  // =========================================================
  // EXPENSES
  // =========================================================

  Future<int> insertExpense(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('expenses', data);
  }

  Future<int> updateExpense(int id, Map<String, dynamic> data) async {
    final db = await database;
    return db.update('expenses', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getExpenses({
    String search = '',
    String? category,
    String? fromDate,
    String? toDate,
    int limit = 1000,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (search.trim().isNotEmpty) {
      conditions.add('(title LIKE ? OR description LIKE ?)');
      args.add('%${search.trim()}%');
      args.add('%${search.trim()}%');
    }

    if (category != null && category.trim().isNotEmpty) {
      conditions.add('category = ?');
      args.add(category);
    }

    if (fromDate != null && fromDate.isNotEmpty) {
      conditions.add('expenseDate >= ?');
      args.add(fromDate);
    }

    if (toDate != null && toDate.isNotEmpty) {
      conditions.add('expenseDate <= ?');
      args.add(toDate);
    }

    return db.query(
      'expenses',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'expenseDate DESC, id DESC',
      limit: limit,
    );
  }

  Future<int> getExpensesTotalToday() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses WHERE expenseDate LIKE ?',
      ['$today%'],
    );
    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> getExpensesTotalThisMonth() async {
    final db = await database;
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses WHERE expenseDate LIKE ?',
      ['$month%'],
    );
    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> getExpensesTotal({String? fromDate, String? toDate}) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (fromDate != null && fromDate.isNotEmpty) {
      conditions.add('expenseDate >= ?');
      args.add(fromDate);
    }
    if (toDate != null && toDate.isNotEmpty) {
      conditions.add('expenseDate <= ?');
      args.add(toDate);
    }

    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM expenses
      ${conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}'}
    ''', args);

    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  // =========================================================
  // SUPPLIERS
  // =========================================================

  Future<List<Map<String, dynamic>>> getSuppliers({String search = ''}) async {
    final db = await database;
    if (search.trim().isEmpty) {
      return db.query(
        'suppliers',
        where: 'isActive = 1',
        orderBy: 'name COLLATE NOCASE ASC',
      );
    }

    return db.query(
      'suppliers',
      where: 'isActive = 1 AND (name LIKE ? OR phone LIKE ?)',
      whereArgs: ['%${search.trim()}%', '%${search.trim()}%'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> getSupplierById(int id) async {
    final db = await database;
    final rows = await db.query(
      'suppliers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insertSupplier(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('suppliers', data);
  }

  Future<int> updateSupplier(int id, Map<String, dynamic> data) async {
    final db = await database;
    return db.update('suppliers', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteSupplier(int id) async {
    final db = await database;
    return db.update(
      'suppliers',
      {'isActive': 0, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getSupplierTransactions(int supplierId) async {
    final db = await database;
    return db.query(
      'supplier_transactions',
      where: 'supplierId = ?',
      whereArgs: [supplierId],
      orderBy: 'createdAt DESC, id DESC',
    );
  }

  Future<int> addSupplierTransaction(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('supplier_transactions', data);
  }

  Future<int> getSupplierBalance(int supplierId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(
        CASE
          WHEN type = 'purchase' THEN amount
          WHEN type = 'payment' THEN -amount
          ELSE 0
        END
      ), 0) AS balance
      FROM supplier_transactions
      WHERE supplierId = ?
    ''', [supplierId]);
    return (rows.first['balance'] as num?)?.toInt() ?? 0;
  }

  Future<List<Map<String, dynamic>>> getSuppliersWithBalances() async {
    final db = await database;
    return db.rawQuery('''
      SELECT s.*, COALESCE(SUM(
        CASE
          WHEN t.type = 'purchase' THEN t.amount
          WHEN t.type = 'payment' THEN -t.amount
          ELSE 0
        END
      ), 0) AS balance
      FROM suppliers s
      LEFT JOIN supplier_transactions t ON t.supplierId = s.id
      WHERE s.isActive = 1
      GROUP BY s.id
      ORDER BY s.name COLLATE NOCASE ASC
    ''');
  }

  Future<int> getTotalSupplierDebt() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(
        CASE
          WHEN type = 'purchase' THEN amount
          WHEN type = 'payment' THEN -amount
          ELSE 0
        END
      ), 0) AS total
      FROM supplier_transactions
    ''');
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  // =========================================================
  // UTILITIES
  // =========================================================

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
