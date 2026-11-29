
import '../models/customer.dart';
import 'database.dart';

class CustomerRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Customer>> getAll({String search = ''}) async {
    final rows = await _db.getCustomersWithBalances();

    final query = search.trim().toLowerCase();
    final filtered = query.isEmpty
        ? rows
        : rows.where((row) {
            final name = (row['name'] as String? ?? '').toLowerCase();
            final phone = (row['phone'] as String? ?? '').toLowerCase();
            return name.contains(query) || phone.contains(query);
          }).toList();

    return filtered.map(Customer.fromMap).toList();
  }

  Future<Customer?> getById(int id) async {
    final row = await _db.getCustomerById(id);
    if (row == null) return null;

    final balance = await _db.getCustomerBalance(id);
    return Customer.fromMap({...row, 'balance': balance});
  }

  Future<int> add({
    required String name,
    String phone = '',
    String address = '',
    String notes = '',
  }) async {
    if (name.trim().isEmpty) {
      throw Exception('نام مشتری را وارد کنید.');
    }

    final now = DateTime.now().toIso8601String();

    return _db.insertCustomer({
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'notes': notes.trim(),
      'isActive': 1,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> update(Customer customer) async {
    if (customer.id == null) {
      throw Exception('شناسه مشتری نامعتبر است.');
    }

    if (customer.name.trim().isEmpty) {
      throw Exception('نام مشتری را وارد کنید.');
    }

    final data = customer.toMap()
      ..remove('id')
      ..remove('createdAt')
      ..['updatedAt'] = DateTime.now().toIso8601String();

    final result = await _db.updateCustomer(customer.id!, data);
    if (result == 0) {
      throw Exception('مشتری پیدا نشد.');
    }
  }

  Future<void> delete(int id) async {
    final customer = await _db.getCustomerById(id);
    if (customer == null) {
      throw Exception('مشتری پیدا نشد.');
    }

    final balance = await _db.getCustomerBalance(id);
    if (balance != 0) {
      throw Exception('مشتری دارای مانده حساب است؛ ابتدا حساب او را تسویه کنید.');
    }

    await _db.deleteCustomer(id);
  }

  Future<int> getBalance(int customerId) {
    return _db.getCustomerBalance(customerId);
  }

  Future<List<CustomerTransaction>> getTransactions(int customerId) async {
    final rows = await _db.getCustomerTransactions(customerId);
    return rows.map(CustomerTransaction.fromMap).toList();
  }

  Future<void> addDebt({
    required int customerId,
    required int amount,
    String description = '',
    String? dueDate,
  }) async {
    if (amount <= 0) {
      throw Exception('مبلغ بدهی باید بیشتر از صفر باشد.');
    }

    final customer = await _db.getCustomerById(customerId);
    if (customer == null) {
      throw Exception('مشتری پیدا نشد.');
    }

    await _db.addCustomerTransaction({
      'customerId': customerId,
      'type': 'debt',
      'amount': amount,
      'description': description.trim(),
      'dueDate': dueDate,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> addPayment({
    required int customerId,
    required int amount,
    String description = '',
  }) async {
    if (amount <= 0) {
      throw Exception('مبلغ پرداخت باید بیشتر از صفر باشد.');
    }

    final customer = await _db.getCustomerById(customerId);
    if (customer == null) {
      throw Exception('مشتری پیدا نشد.');
    }

    final balance = await _db.getCustomerBalance(customerId);

    if (balance <= 0) {
      throw Exception('این مشتری بدهی ندارد.');
    }

    if (amount > balance) {
      throw Exception('مبلغ پرداخت از بدهی مشتری بیشتر است.');
    }

    await _db.addCustomerTransaction({
      'customerId': customerId,
      'type': 'payment',
      'amount': amount,
      'description': description.trim().isEmpty ? 'دریافت وجه از مشتری' : description.trim(),
      'dueDate': null,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<int> totalCustomerDebt() async {
    final customers = await getAll();
    return customers.fold<int>(
      0,
      (sum, customer) => sum + (customer.balance > 0 ? customer.balance : 0),
    );
  }

  Future<List<Customer>> getDebtors() async {
    final customers = await getAll();
    return customers.where((customer) => customer.balance > 0).toList();
  }
}
