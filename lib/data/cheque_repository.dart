
import 'package:sqflite/sqflite.dart';
import 'database.dart';

class ChequeRepository {
  ChequeRepository._();

  static final ChequeRepository instance = ChequeRepository._();

  Future<Database> get _db => AppDatabase.instance.database;

  // وضعیت‌های چک
  static const String pending = 'pending';
  static const String cleared = 'cleared';
  static const String returned = 'returned';

  // ارتقای امن جدول برای مدیریت چک‌ها
  Future<void> ensureChequeSchema() async {
    final db = await _db;

    final columns = await db.rawQuery(
      'PRAGMA table_info(supplier_transactions)',
    );

    final existingColumns = columns
        .map((column) => column['name'].toString())
        .toSet();

    if (!existingColumns.contains('chequeStatus')) {
      await db.execute(
        "ALTER TABLE supplier_transactions "
        "ADD COLUMN chequeStatus TEXT NOT NULL DEFAULT 'pending'",
      );
    }

    if (!existingColumns.contains('chequeStatusUpdatedAt')) {
      await db.execute(
        'ALTER TABLE supplier_transactions '
        'ADD COLUMN chequeStatusUpdatedAt TEXT',
      );
    }

    if (!existingColumns.contains('chequeStatusNote')) {
      await db.execute(
        "ALTER TABLE supplier_transactions "
        "ADD COLUMN chequeStatusNote TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  // دریافت تمام چک‌های تأمین‌کنندگان
  Future<List<Map<String, dynamic>>> getCheques({
    String search = '',
    String? status,
  }) async {
    await ensureChequeSchema();
    final db = await _db;

    final conditions = <String>[
      "type = 'payment'",
      "paymentMethod = 'cheque'",
    ];

    final args = <dynamic>[];

    if (status != null && status.isNotEmpty) {
      conditions.add('chequeStatus = ?');
      args.add(status);
    }

    if (search.trim().isNotEmpty) {
      conditions.add(
        '(chequeNumber LIKE ? OR chequeBank LIKE ? OR description LIKE ?)',
      );
      final value = '%${search.trim()}%';
      args.addAll([value, value, value]);
    }

    return db.rawQuery('''
      SELECT
        t.*,
        s.name AS supplierName,
        s.phone AS supplierPhone
      FROM supplier_transactions t
      LEFT JOIN suppliers s ON s.id = t.supplierId
      WHERE ${conditions.join(' AND ')}
      ORDER BY
        CASE
          WHEN t.chequeStatus = 'returned' THEN 0
          WHEN t.chequeStatus = 'pending' THEN 1
          WHEN t.chequeStatus = 'cleared' THEN 2
          ELSE 3
        END,
        t.dueDate ASC,
        t.id DESC
    ''', args);
  }

  // تغییر وضعیت چک
  Future<void> updateChequeStatus({
    required int transactionId,
    required String status,
    String note = '',
  }) async {
    if (![pending, cleared, returned].contains(status)) {
      throw ArgumentError('وضعیت چک معتبر نیست.');
    }

    await ensureChequeSchema();
    final db = await _db;

    final result = await db.update(
      'supplier_transactions',
      {
        'chequeStatus': status,
        'chequeStatusUpdatedAt': DateTime.now().toIso8601String(),
        'chequeStatusNote': note.trim(),
      },
      where: "id = ? AND type = 'payment' AND paymentMethod = 'cheque'",
      whereArgs: [transactionId],
    );

    if (result != 1) {
      throw StateError('چک پیدا نشد یا وضعیت آن تغییر نکرد.');
    }
  }

  // جمع مبلغ چک‌ها براساس وضعیت
  Future<Map<String, int>> getChequeSummary() async {
    await ensureChequeSchema();
    final db = await _db;

    final rows = await db.rawQuery('''
      SELECT
        chequeStatus,
        COALESCE(SUM(amount), 0) AS total,
        COUNT(*) AS count
      FROM supplier_transactions
      WHERE type = 'payment'
        AND paymentMethod = 'cheque'
      GROUP BY chequeStatus
    ''');

    final summary = <String, int>{
      pending: 0,
      cleared: 0,
      returned: 0,
    };

    for (final row in rows) {
      final status = row['chequeStatus']?.toString() ?? pending;
      summary[status] = (row['total'] as num?)?.toInt() ?? 0;
    }

    return summary;
  }

  // چک‌های سررسید گذشته و هنوز در انتظار
  Future<List<Map<String, dynamic>>> getOverdueCheques() async {
    await ensureChequeSchema();
    final db = await _db;
    final today = DateTime.now().toIso8601String().substring(0, 10);

    return db.rawQuery('''
      SELECT t.*, s.name AS supplierName
      FROM supplier_transactions t
      LEFT JOIN suppliers s ON s.id = t.supplierId
      WHERE t.type = 'payment'
        AND t.paymentMethod = 'cheque'
        AND t.chequeStatus = 'pending'
        AND t.dueDate IS NOT NULL
        AND substr(t.dueDate, 1, 10) < ?
      ORDER BY t.dueDate ASC
    ''', [today]);
  }
}
