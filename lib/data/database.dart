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
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createBaseTables(db);
        await _createCustomerTables(db);
        await _createExpenseTable(db);
        await _createSupplierTables(db);
        await _createPurchaseTables(db);
        await _createDefaultSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createCustomerTables(db);
        }

        if (oldVersion < 3) {
          await _createExpenseTable(db);
        }

        if (oldVersion < 4) {
          await _createSupplierTables(db);
        }

        if (oldVersion < 5) {
          await _createSupplierTables(db);
          await _ensureSupplierInvoiceColumn(db);
          await _createPurchaseTables(db);
        }

        if (oldVersion < 6) {
          await _ensureChequeColumns(db);
        }

        await _createDefaultSettings(db);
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

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_name ON products(name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_category ON products(category)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_price_history_product ON price_history(productId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sales_date ON sales(createdAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sale_items_sale ON sale_items(saleId)',
    );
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

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_customers_name ON customers(name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_customers_phone ON customers(phone)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_customer_transactions_customer ON customer_transactions(customerId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_customer_transactions_date ON customer_transactions(createdAt)',
    );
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

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(expenseDate)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses(category)',
    );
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
        invoiceId INTEGER,
        chequeStatus TEXT NOT NULL DEFAULT 'pending',
        chequeStatusUpdatedAt TEXT,
        chequeStatusNote TEXT NOT NULL DEFAULT '',
        createdAt TEXT NOT NULL,
        FOREIGN KEY(supplierId) REFERENCES suppliers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_suppliers_name ON suppliers(name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_suppliers_phone ON suppliers(phone)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_supplier_transactions_supplier ON supplier_transactions(supplierId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_supplier_transactions_date ON supplier_transactions(createdAt)',
    );
  }

  Future<void> _ensureSupplierInvoiceColumn(Database db) async {
    final columns = await db.rawQuery(
      'PRAGMA table_info(supplier_transactions)',
    );

    final hasInvoiceId = columns.any(
      (column) => column['name'] == 'invoiceId',
    );

    if (!hasInvoiceId) {
      await db.execute(
        'ALTER TABLE supplier_transactions ADD COLUMN invoiceId INTEGER',
      );
    }
  }

  Future<void> _ensureChequeColumns(Database db) async {
    final columns = await db.rawQuery(
      'PRAGMA table_info(supplier_transactions)',
    );

    final columnNames = columns.map((column) => column['name']).toSet();

    if (!columnNames.contains('chequeStatus')) {
      await db.execute(
        "ALTER TABLE supplier_transactions "
        "ADD COLUMN chequeStatus TEXT NOT NULL DEFAULT 'pending'",
      );
    }

    if (!columnNames.contains('chequeStatusUpdatedAt')) {
      await db.execute(
        'ALTER TABLE supplier_transactions '
        'ADD COLUMN chequeStatusUpdatedAt TEXT',
      );
    }

    if (!columnNames.contains('chequeStatusNote')) {
      await db.execute(
        "ALTER TABLE supplier_transactions "
        "ADD COLUMN chequeStatusNote TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> _createPurchaseTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoiceNumber TEXT NOT NULL UNIQUE,
        supplierId INTEGER,
        subtotal INTEGER NOT NULL DEFAULT 0,
        discount INTEGER NOT NULL DEFAULT 0,
        total INTEGER NOT NULL DEFAULT 0,
        paidAmount INTEGER NOT NULL DEFAULT 0,
        paymentMethod TEXT NOT NULL DEFAULT 'cash',
        notes TEXT,
        invoiceDate TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY(supplierId) REFERENCES suppliers(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoiceId INTEGER NOT NULL,
        productId INTEGER,
        productName TEXT NOT NULL,
        unit TEXT NOT NULL DEFAULT 'عدد',
        quantity REAL NOT NULL DEFAULT 0,
        unitPurchasePrice INTEGER NOT NULL DEFAULT 0,
        lineTotal INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(invoiceId) REFERENCES purchase_invoices(id) ON DELETE CASCADE,
        FOREIGN KEY(productId) REFERENCES products(id) ON DELETE SET NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_invoice_date ON purchase_invoices(invoiceDate)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_invoice_supplier ON purchase_invoices(supplierId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_items_invoice ON purchase_items(invoiceId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_supplier_transactions_invoice ON supplier_transactions(invoiceId)',
    );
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

    if (result > 0 && old != null && data.containsKey('price')) {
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
      FROM products
      WHERE isActive = 1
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
      for (final row in rows)
        row['key'] as String: row['value'] as String,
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

    if (items.isEmpty) {
      throw ArgumentError('فاکتور فروش باید حداقل یک کالا داشته باشد.');
    }

    return db.transaction((txn) async {
      final saleId = await txn.insert('sales', sale);
      final now = DateTime.now().toIso8601String();

      for (final item in items) {
        final itemData = Map<String, dynamic>.from(item);
        itemData['saleId'] = saleId;
        itemData.remove('id');

        final quantity = (item['quantity'] as num?)?.toDouble() ?? 0;
        final productId = item['productId'];
        final unitPrice = (item['unitPrice'] as num?)?.toInt() ?? 0;
        final discount = (item['discount'] as num?)?.toInt() ?? 0;

        if (!quantity.isFinite ||
            quantity <= 0 ||
            unitPrice < 0 ||
            discount < 0) {
          throw ArgumentError('مقدار یا قیمت کالا در فروش معتبر نیست.');
        }

        await txn.insert('sale_items', itemData);

        if (productId != null) {
          final product = await txn.query(
            'products',
            columns: ['id', 'stock', 'isActive'],
            where: 'id = ?',
            whereArgs: [productId],
            limit: 1,
          );

          final isActive = product.isEmpty
              ? 0
              : (product.first['isActive'] as num?)?.toInt() ?? 0;

          if (product.isEmpty || isActive != 1) {
            throw ArgumentError('کالای فروش وجود ندارد یا غیرفعال است.');
          }

          final stock = (product.first['stock'] as num?)?.toDouble() ?? 0;

          if (stock < quantity) {
            throw ArgumentError('موجودی کالا برای این فروش کافی نیست.');
          }

          final updateCount = await txn.rawUpdate(
            '''
            UPDATE products
            SET stock = stock - ?, updatedAt = ?
            WHERE id = ? AND stock >= ?
            ''',
            [quantity, now, productId, quantity],
          );

          if (updateCount != 1) {
            throw ArgumentError(
              'کاهش موجودی انجام نشد؛ موجودی کالا را بررسی کنید.',
            );
          }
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
      return db.query(
        'sales',
        orderBy: 'createdAt DESC',
        limit: limit,
      );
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

  Future<int> deleteSale(int saleId) async {
    final db = await database;

    return db.transaction((txn) async {
      final items = await txn.query(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleId],
      );

      for (final item in items) {
        final productId = item['productId'];
        if (productId == null) continue;

        final quantity = (item['quantity'] as num?)?.toDouble() ?? 0;

        await txn.rawUpdate(
          '''
          UPDATE products
          SET stock = stock + ?, updatedAt = ?
          WHERE id = ?
          ''',
          [quantity, DateTime.now().toIso8601String(), productId],
        );
      }

      await txn.delete(
        'sale_items',
        where: 'saleId = ?',
        whereArgs: [saleId],
      );

      return txn.delete(
        'sales',
        where: 'id = ?',
        whereArgs: [saleId],
      );
    });
  }

  Future<int> getSalesTotalToday() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);

    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) AS total '
      'FROM sales WHERE createdAt LIKE ?',
      ['$today%'],
    );

    return (rows.first['total'] as num?)?.toInt() ?? 0;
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
    return db.update(
      'customers',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    return db.update(
      'customers',
      {
        'isActive': 0,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getCustomers({
    String search = '',
  }) async {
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
      whereArgs: [
        '%${search.trim()}%',
        '%${search.trim()}%',
      ],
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

  Future<List<Map<String, dynamic>>> getCustomerTransactions(
    int customerId,
  ) async {
    final db = await database;
    return db.query(
      'customer_transactions',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'createdAt DESC, id DESC',
    );
  }

  Future<int> addCustomerTransaction(
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final customerId = (data['customerId'] as num?)?.toInt();
    final amount = (data['amount'] as num?)?.toInt() ?? 0;
    final type = data['type']?.toString() ?? '';

    if (customerId == null) {
      throw ArgumentError('مشتری انتخاب نشده است.');
    }

    if (type != 'debt' && type != 'payment') {
      throw ArgumentError('نوع تراکنش مشتری معتبر نیست.');
    }

    if (amount <= 0) {
      throw ArgumentError('مبلغ تراکنش باید بیشتر از صفر باشد.');
    }

    final customer = await db.query(
      'customers',
      columns: ['id'],
      where: 'id = ? AND isActive = 1',
      whereArgs: [customerId],
      limit: 1,
    );

    if (customer.isEmpty) {
      throw ArgumentError('مشتری وجود ندارد یا غیرفعال است.');
    }

    final transactionData = Map<String, dynamic>.from(data)
      ..remove('id')
      ..['customerId'] = customerId
      ..['amount'] = amount
      ..['type'] = type
      ..['createdAt'] ??= DateTime.now().toIso8601String();

    return db.insert(
      'customer_transactions',
      transactionData,
    );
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
      FROM customer_transactions
      WHERE customerId = ?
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

  Future<int> updateExpense(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;
    return db.update(
      'expenses',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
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
      'SELECT COALESCE(SUM(amount), 0) AS total '
      'FROM expenses WHERE expenseDate LIKE ?',
      ['$today%'],
    );

    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> getExpensesTotalThisMonth() async {
    final db = await database;
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total '
      'FROM expenses WHERE expenseDate LIKE ?',
      ['$month%'],
    );

    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> getExpensesTotal({
    String? fromDate,
    String? toDate,
  }) async {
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

  Future<int> insertSupplier(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('suppliers', data);
  }

  Future<int> updateSupplier(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;
    return db.update(
      'suppliers',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSupplier(int id) async {
    final db = await database;
    return db.update(
      'suppliers',
      {
        'isActive': 0,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getSuppliers({
    String search = '',
  }) async {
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
      whereArgs: [
        '%${search.trim()}%',
        '%${search.trim()}%',
      ],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  Future<Map<String, dynamic>?> getSupplierById(int id) async {
    final db = await database;
    final rows = await db.query(
      'suppliers',
      where: 'id = ? AND isActive = 1',
      whereArgs: [id],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getSupplierTransactions(
    int supplierId,
  ) async {
    final db = await database;
    return db.query(
      'supplier_transactions',
      where: 'supplierId = ?',
      whereArgs: [supplierId],
      orderBy: 'createdAt DESC, id DESC',
    );
  }

  Future<int> addSupplierTransaction(
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final supplierId = (data['supplierId'] as num?)?.toInt();
    final type = data['type']?.toString() ?? '';
    final amount = (data['amount'] as num?)?.toInt() ?? 0;
    final paymentMethod = data['paymentMethod']?.toString() ?? 'cash';

    if (supplierId == null) {
      throw ArgumentError('تأمین‌کننده انتخاب نشده است.');
    }

    if (type != 'purchase' && type != 'payment') {
      throw ArgumentError('نوع تراکنش تأمین‌کننده معتبر نیست.');
    }

    if (amount <= 0) {
      throw ArgumentError('مبلغ تراکنش باید بیشتر از صفر باشد.');
    }

    if (type == 'payment' &&
        paymentMethod != 'cash' &&
        paymentMethod != 'cheque') {
      throw ArgumentError('روش پرداخت معتبر نیست.');
    }

    return db.transaction((txn) async {
      final supplier = await txn.query(
        'suppliers',
        columns: ['id'],
        where: 'id = ? AND isActive = 1',
        whereArgs: [supplierId],
        limit: 1,
      );

      if (supplier.isEmpty) {
        throw ArgumentError(
          'تأمین‌کننده وجود ندارد یا غیرفعال است.',
        );
      }

      if (type == 'payment') {
        final balanceRows = await txn.rawQuery('''
          SELECT COALESCE(SUM(
            CASE
              WHEN type = 'purchase' THEN amount
              WHEN type = 'payment' AND (
                COALESCE(paymentMethod, 'cash') != 'cheque'
                OR COALESCE(chequeStatus, 'pending') = 'cleared'
              ) THEN -amount
              ELSE 0
            END
          ), 0) AS balance
          FROM supplier_transactions
          WHERE supplierId = ?
        ''', [supplierId]);

        final pendingRows = await txn.rawQuery('''
          SELECT COALESCE(SUM(amount), 0) AS pending
          FROM supplier_transactions
          WHERE supplierId = ?
            AND type = 'payment'
            AND paymentMethod = 'cheque'
            AND COALESCE(chequeStatus, 'pending') = 'pending'
        ''', [supplierId]);

        final balance =
            (balanceRows.first['balance'] as num?)?.toInt() ?? 0;

        final pending =
            (pendingRows.first['pending'] as num?)?.toInt() ?? 0;

        final available = balance - pending;

        if (available <= 0) {
          throw ArgumentError(
            'مانده قابل پرداخت این تأمین‌کننده صفر است. '
            'چک‌های در انتظار وصول نیز محاسبه شده‌اند.',
          );
        }

        if (amount > available) {
          throw ArgumentError(
            'مبلغ پرداخت بیشتر از مانده قابل پرداخت است. '
            'مانده بدهی: $balance تومان، '
            'چک‌های در انتظار: $pending تومان، '
            'مانده قابل پرداخت: $available تومان',
          );
        }
      }

      final transactionData = Map<String, dynamic>.from(data)
        ..remove('id')
        ..['supplierId'] = supplierId
        ..['type'] = type
        ..['amount'] = amount
        ..['createdAt'] ??= DateTime.now().toIso8601String();

      if (type == 'payment' && paymentMethod == 'cheque') {
        final status =
            transactionData['chequeStatus']?.toString() ?? 'pending';

        if (status != 'pending' && status != 'cleared') {
          throw ArgumentError('وضعیت چک معتبر نیست.');
        }

        transactionData['paymentMethod'] = 'cheque';
        transactionData['chequeStatus'] = status;
      } else {
        transactionData.remove('chequeStatus');
        transactionData.remove('chequeStatusUpdatedAt');
        transactionData.remove('chequeStatusNote');

        if (type == 'payment') {
          transactionData['paymentMethod'] = 'cash';
          transactionData.remove('chequeNumber');
          transactionData.remove('chequeBank');
        }
      }

      return txn.insert(
        'supplier_transactions',
        transactionData,
      );
    });
  }

  Future<int> getSupplierBalance(int supplierId) async {
    final db = await database;

    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(
        CASE
          WHEN type = 'purchase' THEN amount
          WHEN type = 'payment' AND (
            COALESCE(paymentMethod, 'cash') != 'cheque'
            OR COALESCE(chequeStatus, 'pending') = 'cleared'
          ) THEN -amount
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
          WHEN t.type = 'payment' AND (
            COALESCE(t.paymentMethod, 'cash') != 'cheque'
            OR COALESCE(t.chequeStatus, 'pending') = 'cleared'
          ) THEN -t.amount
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
          WHEN type = 'payment' AND (
            COALESCE(paymentMethod, 'cash') != 'cheque'
            OR COALESCE(chequeStatus, 'pending') = 'cleared'
          ) THEN -amount
          ELSE 0
        END
      ), 0) AS total
      FROM supplier_transactions
    ''');

    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }
    // =========================================================
  // PURCHASE INVOICES
  // =========================================================

  Future<int> recordPurchaseInvoice(
    Map<String, dynamic> invoice,
    List<Map<String, dynamic>> items,
  ) async {
    final db = await database;

    if (items.isEmpty) {
      throw ArgumentError('فاکتور خرید باید حداقل یک کالا داشته باشد.');
    }

    return db.transaction((txn) async {
      final invoiceNumber =
          invoice['invoiceNumber']?.toString().trim() ?? '';

      final subtotal = (invoice['subtotal'] as num?)?.toInt() ?? 0;
      final discount = (invoice['discount'] as num?)?.toInt() ?? 0;
      final total = (invoice['total'] as num?)?.toInt() ?? 0;
      final paid = (invoice['paidAmount'] as num?)?.toInt() ?? 0;
      final supplierId = (invoice['supplierId'] as num?)?.toInt();
      final paymentMethod =
          invoice['paymentMethod']?.toString() ?? 'cash';

      if (invoiceNumber.isEmpty) {
        throw ArgumentError('شماره فاکتور خرید وارد نشده است.');
      }

      if (subtotal < 0 || discount < 0 || total < 0 || paid < 0) {
        throw ArgumentError('مبالغ فاکتور نمی‌توانند منفی باشند.');
      }

      if (discount > subtotal) {
        throw ArgumentError(
          'تخفیف نمی‌تواند بیشتر از مبلغ فاکتور باشد.',
        );
      }

      if (total != subtotal - discount) {
        throw ArgumentError(
          'مبلغ نهایی فاکتور با تخفیف مطابقت ندارد.',
        );
      }

      if (paid > total) {
        throw ArgumentError(
          'مبلغ پرداختی نمی‌تواند بیشتر از مبلغ فاکتور باشد.',
        );
      }

      if (paymentMethod != 'cash' && paymentMethod != 'cheque') {
        throw ArgumentError('روش پرداخت فاکتور معتبر نیست.');
      }

      // بررسی مجموع اقلام فاکتور
      var calculatedSubtotal = 0;

      for (final rawItem in items) {
        final quantity =
            (rawItem['quantity'] as num?)?.toDouble() ?? 0;

        final price =
            (rawItem['unitPurchasePrice'] as num?)?.toInt() ?? 0;

        if (!quantity.isFinite || quantity <= 0 || price < 0) {
          throw ArgumentError(
            'مقدار یا قیمت کالا در فاکتور معتبر نیست.',
          );
        }

        calculatedSubtotal += (quantity * price).round();
      }

      if (calculatedSubtotal != subtotal) {
        throw ArgumentError(
          'جمع اقلام فاکتور ($calculatedSubtotal) '
          'با مبلغ ثبت‌شده ($subtotal) برابر نیست.',
        );
      }

      // بررسی تأمین‌کننده و کنترل مانده حساب
      if (supplierId != null) {
        final supplier = await txn.query(
          'suppliers',
          columns: ['id'],
          where: 'id = ? AND isActive = 1',
          whereArgs: [supplierId],
          limit: 1,
        );

        if (supplier.isEmpty) {
          throw ArgumentError(
            'تأمین‌کننده انتخاب‌شده وجود ندارد یا غیرفعال است.',
          );
        }

        // چک‌های قبلی که هنوز وصول نشده‌اند
        final pendingRows = await txn.rawQuery('''
          SELECT COALESCE(SUM(amount), 0) AS pending
          FROM supplier_transactions
          WHERE supplierId = ?
            AND type = 'payment'
            AND paymentMethod = 'cheque'
            AND COALESCE(chequeStatus, 'pending') = 'pending'
        ''', [supplierId]);

        final pending =
            (pendingRows.first['pending'] as num?)?.toInt() ?? 0;

        // مانده فعلی حساب تأمین‌کننده
        final balanceRows = await txn.rawQuery('''
          SELECT COALESCE(SUM(
            CASE
              WHEN type = 'purchase' THEN amount
              WHEN type = 'payment' AND (
                COALESCE(paymentMethod, 'cash') != 'cheque'
                OR COALESCE(chequeStatus, 'pending') = 'cleared'
              ) THEN -amount
              ELSE 0
            END
          ), 0) AS balance
          FROM supplier_transactions
          WHERE supplierId = ?
        ''', [supplierId]);

        final currentBalance =
            (balanceRows.first['balance'] as num?)?.toInt() ?? 0;

        // پرداخت نقدی فوراً بدهی را کم می‌کند.
        final cashPaid = paymentMethod == 'cash' ? paid : 0;

        // چک تا زمان وصول، بدهی را کم نمی‌کند؛
        // اما برای جلوگیری از پرداخت بیش از بدهی، تعهد آن لحاظ می‌شود.
        final newPendingCheque =
            paymentMethod == 'cheque' ? paid : 0;

        final availableAfterInvoice =
            currentBalance +
            total -
            cashPaid -
            pending -
            newPendingCheque;

        if (availableAfterInvoice < 0) {
          throw ArgumentError(
            'این پرداخت باعث بیشتر شدن پرداخت‌ها از بدهی می‌شود. '
            'چک‌های در انتظار وصول نیز در محاسبه لحاظ شده‌اند.',
          );
        }
      }

      final now = DateTime.now().toIso8601String();

      // فقط ستون‌های معتبر جدول فاکتور ذخیره می‌شوند.
      final invoiceData = <String, dynamic>{
        'invoiceNumber': invoiceNumber,
        'supplierId': supplierId,
        'subtotal': subtotal,
        'discount': discount,
        'total': total,
        'paidAmount': paid,
        'paymentMethod': paymentMethod,
        'notes': invoice['notes'],
        'invoiceDate': invoice['invoiceDate'],
        'createdAt': invoice['createdAt'] ?? now,
      };

      if (invoiceData['invoiceDate'] == null ||
          invoiceData['invoiceDate'].toString().trim().isEmpty) {
        throw ArgumentError('تاریخ فاکتور خرید مشخص نشده است.');
      }

      final invoiceId = await txn.insert(
        'purchase_invoices',
        invoiceData,
      );

      // ثبت اقلام فاکتور و افزایش موجودی کالاها
      for (final rawItem in items) {
        final quantity =
            (rawItem['quantity'] as num?)?.toDouble() ?? 0;

        final price =
            (rawItem['unitPurchasePrice'] as num?)?.toInt() ?? 0;

        final lineTotal = (quantity * price).round();

        final productId =
            (rawItem['productId'] as num?)?.toInt();

        final itemData = <String, dynamic>{
          'invoiceId': invoiceId,
          'productId': productId,
          'productName': rawItem['productName'],
          'unit': rawItem['unit'] ?? 'عدد',
          'quantity': quantity,
          'unitPurchasePrice': price,
          'lineTotal': lineTotal,
        };

        if (itemData['productName'] == null ||
            itemData['productName'].toString().trim().isEmpty) {
          throw ArgumentError(
            'نام یکی از کالاهای فاکتور مشخص نشده است.',
          );
        }

        await txn.insert('purchase_items', itemData);

        if (productId != null) {
          final product = await txn.query(
            'products',
            columns: ['id'],
            where: 'id = ?',
            whereArgs: [productId],
            limit: 1,
          );

          if (product.isEmpty) {
            throw ArgumentError(
              'کالای انتخاب‌شده وجود ندارد.',
            );
          }

          await txn.rawUpdate(
            '''
            UPDATE products
            SET stock = stock + ?,
                purchasePrice = ?,
                updatedAt = ?
            WHERE id = ?
            ''',
            [quantity, price, now, productId],
          );
        }
      }

      // ثبت تراکنش بدهی فاکتور برای تأمین‌کننده
      if (supplierId != null) {
        await txn.insert('supplier_transactions', {
          'supplierId': supplierId,
          'type': 'purchase',
          'amount': total,
          'description': 'فاکتور خرید $invoiceNumber',
          'dueDate': null,
          'paymentMethod': 'invoice',
          'chequeNumber': null,
          'chequeBank': null,
          'invoiceId': invoiceId,
          'createdAt': now,
        });

        // ثبت پرداخت همزمان با فاکتور
        if (paid > 0) {
          final paymentData = <String, dynamic>{
            'supplierId': supplierId,
            'type': 'payment',
            'amount': paid,
            'description': 'پرداخت هنگام ثبت فاکتور $invoiceNumber',
            'dueDate': paymentMethod == 'cheque'
                ? invoice['paymentDueDate']
                : null,
            'paymentMethod': paymentMethod,
            'chequeNumber': paymentMethod == 'cheque'
                ? invoice['chequeNumber']
                : null,
            'chequeBank': paymentMethod == 'cheque'
                ? invoice['chequeBank']
                : null,
            'invoiceId': invoiceId,
            'createdAt': now,
          };

          if (paymentMethod == 'cheque') {
            paymentData['chequeStatus'] = 'pending';
          }

          await txn.insert(
            'supplier_transactions',
            paymentData,
          );
        }
      }

      return invoiceId;
    });
  }

  Future<List<Map<String, dynamic>>> getPurchaseInvoices({
    String search = '',
    int limit = 500,
  }) async {
    final db = await database;

    if (search.trim().isEmpty) {
      return db.rawQuery('''
        SELECT p.*, s.name AS supplierName
        FROM purchase_invoices p
        LEFT JOIN suppliers s ON s.id = p.supplierId
        ORDER BY p.invoiceDate DESC, p.id DESC
        LIMIT ?
      ''', [limit]);
    }

    return db.rawQuery('''
      SELECT p.*, s.name AS supplierName
      FROM purchase_invoices p
      LEFT JOIN suppliers s ON s.id = p.supplierId
      WHERE p.invoiceNumber LIKE ? OR s.name LIKE ?
      ORDER BY p.invoiceDate DESC, p.id DESC
      LIMIT ?
    ''', [
      '%${search.trim()}%',
      '%${search.trim()}%',
      limit,
    ]);
  }

  Future<Map<String, dynamic>?> getPurchaseInvoiceById(
    int id,
  ) async {
    final db = await database;

    final rows = await db.rawQuery('''
      SELECT p.*, s.name AS supplierName
      FROM purchase_invoices p
      LEFT JOIN suppliers s ON s.id = p.supplierId
      WHERE p.id = ?
      LIMIT 1
    ''', [id]);

    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getPurchaseItems(
    int invoiceId,
  ) async {
    final db = await database;

    return db.query(
      'purchase_items',
      where: 'invoiceId = ?',
      whereArgs: [invoiceId],
      orderBy: 'id ASC',
    );
  }

  Future<int> getPurchaseTotal({
    String? fromDate,
    String? toDate,
  }) async {
    final db = await database;
    final filters = <String>[];
    final args = <dynamic>[];

    if (fromDate != null && fromDate.isNotEmpty) {
      filters.add('invoiceDate >= ?');
      args.add(fromDate);
    }

    if (toDate != null && toDate.isNotEmpty) {
      filters.add('invoiceDate <= ?');
      args.add(toDate);
    }

    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(total), 0) AS total
      FROM purchase_invoices
      ${filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}'}
    ''', args);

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
