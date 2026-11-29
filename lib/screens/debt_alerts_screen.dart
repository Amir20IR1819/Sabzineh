
import 'package:flutter/material.dart';

import '../data/customer_repository.dart';
import '../models/customer.dart';
import '../utils/formatters.dart';

class DebtAlertsScreen extends StatefulWidget {
  const DebtAlertsScreen({super.key});

  @override
  State<DebtAlertsScreen> createState() => _DebtAlertsScreenState();
}

class _DebtAlertsScreenState extends State<DebtAlertsScreen> {
  final CustomerRepository _repository = CustomerRepository();

  List<Customer> _customers = [];
  bool _loading = true;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final customers = await _repository.getAll();
      if (!mounted) return;
      setState(() {
        _customers = customers.where((c) => c.balance > 0).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('خطا در دریافت بدهی‌ها: $e');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<List<CustomerTransaction>> _getTransactions(Customer customer) {
    return _repository.getTransactions(customer.id!);
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    try {
      return DateTime.parse(value).toLocal();
    } catch (_) {
      return null;
    }
  }

  String _dateLabel(DateTime date) {
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }

  String _status(DateTime? date) {
    if (date == null) return 'بدون سررسید';
    final today = DateTime.now();
    final due = DateTime(date.year, date.month, date.day);
    final current = DateTime(today.year, today.month, today.day);

    if (due.isBefore(current)) return 'سررسید گذشته';

    final difference = due.difference(current).inDays;
    if (difference <= 7) return 'نزدیک سررسید';
    return 'دارای مهلت';
  }

  Color _statusColor(String status) {
    if (status == 'سررسید گذشته') return Colors.red;
    if (status == 'نزدیک سررسید') return Colors.orange;
    if (status == 'بدون سررسید') return Colors.blueGrey;
    return Colors.green;
  }

  List<Customer> get _filteredCustomers {
    if (_filter == 'all') return _customers;
    if (_filter == 'high') {
      return _customers.where((c) => c.balance >= 1000000).toList();
    }
    if (_filter == 'low') {
      return _customers.where((c) => c.balance < 1000000).toList();
    }
    return _customers;
  }

  int get _totalDebt => _customers.fold<int>(
    0,
    (sum, customer) => sum + customer.balance,
  );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('هشدار و سررسید بدهی'),
          actions: [
            IconButton(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              tooltip: 'به‌روزرسانی',
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Card(
                    margin: const EdgeInsets.all(12),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.account_balance_wallet),
                      ),
                      title: const Text('مجموع بدهی مشتریان'),
                      subtitle: Text(
                        '${SabzinehFormatters.money(_totalDebt)} تومان',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      trailing: Text('${_customers.length} مشتری'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('همه'),
                          selected: _filter == 'all',
                          onSelected: (_) => setState(() => _filter = 'all'),
                        ),
                        ChoiceChip(
                          label: const Text('یک میلیون به بالا'),
                          selected: _filter == 'high',
                          onSelected: (_) => setState(() => _filter = 'high'),
                        ),
                        ChoiceChip(
                          label: const Text('زیر یک میلیون'),
                          selected: _filter == 'low',
                          onSelected: (_) => setState(() => _filter = 'low'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _filteredCustomers.isEmpty
                        ? const Center(
                            child: Text('مشتری بدهکاری برای نمایش وجود ندارد.'),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _filteredCustomers.length,
                            itemBuilder: (context, index) {
                              final customer = _filteredCustomers[index];
                              return _customerCard(customer);
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _customerCard(Customer customer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: const Icon(Icons.person_outline),
        title: Text(
          customer.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'مانده: ${SabzinehFormatters.money(customer.balance)} تومان',
        ),
        children: [
          FutureBuilder<List<CustomerTransaction>>(
            future: _getTransactions(customer),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('خطا در دریافت تراکنش‌ها'),
                );
              }

              final transactions = snapshot.data ?? [];
              final debts = transactions.where((t) => t.type == 'debt').toList();

              if (debts.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('تراکنش بدهی ثبت نشده است.'),
                );
              }

              return Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'تراکنش‌های بدهی (پرداخت‌ها به بدهی‌های جداگانه تخصیص داده نشده‌اند)',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  ...debts.map((transaction) {
                    final due = _parseDate(transaction.dueDate);
                    final status = _status(due);
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.event_note,
                        color: _statusColor(status),
                      ),
                      title: Text(
                        '${SabzinehFormatters.money(transaction.amount)} تومان',
                      ),
                      subtitle: Text(
                        '${transaction.description.isEmpty ? 'بدهی' : transaction.description}'
                        '\nسررسید: ${due == null ? 'تعیین نشده' : _dateLabel(due)}',
                      ),
                      trailing: Text(
                        status,
                        style: TextStyle(
                          color: _statusColor(status),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
