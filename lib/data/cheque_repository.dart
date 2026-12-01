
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

  static const List<String> _validStatuses = [
    pending,
    cleared,
    returned,
  ];

  // =========================================================
  // SCHEMA
  // =========================================================

  /// ارتقای امن و قابل تکرار جدول چک‌ها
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

  // =========================================================
  // GET CHEQUES
  // =========================================================

  /// دریافت چک‌ها با قابلیت جستجو و فیلتر وضعیت
  Future<List<Map<String, dynamic>>> getCheques({
    String search = '',
    String? status,
  }) async {
    await ensureChequeSchema();
    final db = await _db;

    if (status != null &&
        status.isNotEmpty &&
        !_validStatuses.contains(status)) {
      throw ArgumentError('فیلتر وضعیت چک معتبر نیست.');
    }

    final conditions = <String>[
      "t.type = 'payment'",
      "t.paymentMethod = 'cheque'",
    ];

    final args = <dynamic>[];

    if (status != null && status.isNotEmpty) {
      conditions.add('COALESCE(t.chequeStatus, ?) = ?');
      args.add(pending);
      args.add(status);
    }

    if (search.trim().isNotEmpty) {
      conditions.add(
        '(t.chequeNumber LIKE ? OR t.chequeBank LIKE ? OR t.description LIKE ? OR s.name LIKE ?)',
      );

      final value = '%${search.trim()}%';
      args.addAll([value, value, value, value]);
    }

    return db.rawQuery('''
      SELECT
        t.*,
        COALESCE(t.chequeStatus, 'pending') AS chequeStatus,
        s.name AS supplierName,
        s.phone AS supplierPhone
      FROM supplier_transactions t
      LEFT JOIN suppliers s ON s.id = t.supplierId
      WHERE ${conditions.join(' AND ')}
      ORDER BY
        CASE
          WHEN COALESCE(t.chequeStatus, 'pending') = 'returned' THEN 0
          WHEN COALESCE(t.chequeStatus, 'pending') = 'pending' THEN 1
          WHEN COALESCE(t.chequeStatus, 'pending') = 'cleared' THEN 2
          ELSE 3
        END,
        t.dueDate ASC,
        t.id DESC
    ''', args);
  }

  // =========================================================
  // UPDATE CHEQUE STATUS
  // =========================================================

  /// تغییر وضعیت چک بدون ایجاد تراکنش مالی جدید
  ///
  /// وضعیت چک در محاسبه بدهی تأمین‌کننده اثر می‌گذارد:
  /// pending  = بدهی را کاهش نمی‌دهد
  /// cleared  = بدهی را کاهش می‌دهد
  /// returned = بدهی را کاهش نمی‌دهد
  ///
  /// این متد فقط وضعیت همان تراکنش را به‌روزرسانی می‌کند
  /// و هیچ پرداخت جدیدی در جدول ثبت نمی‌کند.
  Future<void> updateChequeStatus({
    required int transactionId,
    required String status,
    String note = '',
  }) async {
    if (!_validStatuses.contains(status)) {
      throw ArgumentError('وضعیت چک معتبر نیست.');
    }

    await ensureChequeSchema();
    final db = await _db;

    await db.transaction((txn) async {
      final existing = await txn.query(
        'supplier_transactions',
        columns: ['id', 'chequeStatus', 'amount', 'supplierId'],
        where: "id = ? AND type = 'payment' AND paymentMethod = 'cheque'",
        whereArgs: [transactionId],
        limit: 1,
      );

      if (existing.isEmpty) {
        throw StateError('چک موردنظر پیدا نشد.');
      }

      final result = await txn.update(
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
        throw StateError('تغییر وضعیت چک انجام نشد.');
      }
    });
  }

  // =========================================================
  // CHEQUE SUMMARY
  // =========================================================

  /// جمع مبلغ چک‌ها بر اساس وضعیت
  Future<Map<String, int>> getChequeSummary() async {
    await ensureChequeSchema();
    final db = await _db;

    final rows = await db.rawQuery('''
      SELECT
        COALESCE(chequeStatus, 'pending') AS chequeStatus,
        COALESCE(SUM(amount), 0) AS total,
        COUNT(*) AS count
      FROM supplier_transactions
      WHERE type = 'payment'
        AND paymentMethod = 'cheque'
      GROUP BY COALESCE(chequeStatus, 'pending')
    ''');

    final summary = <String, int>{
      pending: 0,
      cleared: 0,
      returned: 0,
    };

    for (final row in rows) {
      final currentStatus = row['chequeStatus']?.toString() ?? pending;

      if (summary.containsKey(currentStatus)) {
        summary[currentStatus] =
            (row['total'] as num?)?.toInt() ?? 0;
      }
    }

    return summary;
  }

  // =========================================================
  // OVERDUE CHEQUES
  // =========================================================

  /// چک‌های سررسید گذشته و همچنان در انتظار
  Future<List<Map<String, dynamic>>> getOverdueCheques() async {
    await ensureChequeSchema();
    final db = await _db;

    final today = DateTime.now().toIso8601String().substring(0, 10);

    return db.rawQuery('''
      SELECT
        t.*,
        COALESCE(t.chequeStatus, 'pending') AS chequeStatus,
        s.name AS supplierName,
        s.phone AS supplierPhone
      FROM supplier_transactions t
      LEFT JOIN suppliers s ON s.id = t.supplierId
      WHERE t.type = 'payment'
        AND t.paymentMethod = 'cheque'
        AND COALESCE(t.chequeStatus, 'pending') = 'pending'
        AND t.dueDate IS NOT NULL
        AND substr(t.dueDate, 1, 10) < ?
      ORDER BY t.dueDate ASC, t.id ASC
    ''', [today]);
  }
}
