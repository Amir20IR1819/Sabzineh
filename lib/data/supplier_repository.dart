```dart
import '../models/supplier.dart';
import 'database.dart';

class SupplierRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Supplier>> getAll({String search = ''}) async {
    final rows = await _db.getSuppliers(search: search);
    return rows.map(Supplier.fromMap).toList();
  }

  Future<Supplier?> getById(int id) async {
    final row = await _db.getSupplierById(id);
    if (row == null) return null;
    return Supplier.fromMap(row);
  }

  Future<int> add(Supplier supplier) async {
    if (supplier.name.trim().isEmpty) {
      throw Exception('نام تأمین‌کننده الزامی است.');
    }

    final data = supplier.toMap()..remove('id');
    data['name'] = supplier.name.trim();

    return _db.insertSupplier(data);
  }

  Future<int> update(Supplier supplier) async {
    if (supplier.id == null) {
      throw Exception('شناسه تأمین‌کننده معتبر نیست.');
    }

    if (supplier.name.trim().isEmpty) {
      throw Exception('نام تأمین‌کننده الزامی است.');
    }

    final data = supplier.toMap()
      ..remove('id')
      ..['name'] = supplier.name.trim()
      ..['updatedAt'] = DateTime.now().toIso8601String();

    return _db.updateSupplier(supplier.id!, data);
  }

  Future<int> deactivate(int id) async {
    final balance = await getBalance(id);

    if (balance != 0) {
      throw Exception(
        'تأمین‌کننده دارای مانده حساب است؛ ابتدا حساب را تسویه کن.',
      );
    }

    return _db.deleteSupplier(id);
  }

  Future<int> getBalance(int supplierId) =>
      _db.getSupplierBalance(supplierId);

  Future<List<SupplierTransaction>> getTransactions(
    int supplierId,
  ) async {
    final rows = await _db.getSupplierTransactions(supplierId);
    return rows.map(SupplierTransaction.fromMap).toList();
  }

  Future<int> recordPurchase({
    required int supplierId,
    required int amount,
    required String description,
    String? dueDate,
  }) async {
    if (supplierId <= 0) {
      throw Exception('تأمین‌کننده معتبر نیست.');
    }

    if (amount <= 0) {
      throw Exception('مبلغ خرید باید بیشتر از صفر باشد.');
    }

    return _db.addSupplierTransaction({
      'supplierId': supplierId,
      'type': 'purchase',
      'amount': amount,
      'description': description.trim(),
      'dueDate': dueDate,
      'paymentMethod': 'invoice',
      'chequeNumber': null,
      'chequeBank': null,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<int> recordPayment({
    required int supplierId,
    required int amount,
    required String description,
    String paymentMethod = 'cash',
    String? dueDate,
    String? chequeNumber,
    String? chequeBank,
  }) async {
    if (supplierId <= 0) {
      throw Exception('تأمین‌کننده معتبر نیست.');
    }

    if (amount <= 0) {
      throw Exception('مبلغ پرداخت باید بیشتر از صفر باشد.');
    }

    if (paymentMethod != 'cash' && paymentMethod != 'cheque') {
      throw Exception('روش پرداخت معتبر نیست.');
    }

    final balance = await getBalance(supplierId);

    if (balance <= 0) {
      throw Exception('این تأمین‌کننده بدهی قابل پرداخت ندارد.');
    }

    if (amount > balance) {
      throw Exception('مبلغ پرداخت نمی‌تواند بیشتر از مانده بدهی باشد.');
    }

    final isCheque = paymentMethod == 'cheque';

    if (isCheque && (chequeNumber == null || chequeNumber.trim().isEmpty)) {
      throw Exception('شماره چک را وارد کن.');
    }

    if (isCheque && (dueDate == null || dueDate.trim().isEmpty)) {
      throw Exception('تاریخ سررسید چک را انتخاب کن.');
    }

    return _db.addSupplierTransaction({
      'supplierId': supplierId,
      'type': 'payment',
      'amount': amount,
      'description': description.trim().isEmpty
          ? (isCheque ? 'پرداخت با چک' : 'پرداخت نقدی')
          : description.trim(),
      'dueDate': dueDate,
      'paymentMethod': paymentMethod,
      'chequeNumber': isCheque ? chequeNumber!.trim() : null,
      'chequeBank': isCheque ? chequeBank?.trim() : null,
      'chequeStatus': isCheque ? 'pending' : null,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<int> totalDebt() => _db.getTotalSupplierDebt();

  Future<List<Map<String, dynamic>>> getSuppliersWithBalances() =>
      _db.getSuppliersWithBalances();
}
```
