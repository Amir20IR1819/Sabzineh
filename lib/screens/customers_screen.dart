
import 'package:flutter/material.dart';

import '../data/customer_repository.dart';
import '../models/customer.dart';
import '../utils/formatters.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final CustomerRepository _repository = CustomerRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Customer> _customers = [];
  bool _loading = true;

  int get _totalDebt => _customers.fold<int>(
        0,
        (sum, customer) => sum + (customer.balance > 0 ? customer.balance : 0),
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({String search = ''}) async {
    setState(() => _loading = true);

    try {
      final customers = await _repository.getAll(search: search);
      if (!mounted) return;
      setState(() => _customers = customers);
    } catch (e) {
      _message('خطا در دریافت مشتریان: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _addCustomer() async {
    final result = await showDialog<CustomerFormResult>(
      context: context,
      builder: (_) => const CustomerFormDialog(),
    );

    if (result == null) return;

    try {
      await _repository.add(
        name: result.name,
        phone: result.phone,
        address: result.address,
        notes: result.notes,
      );
      await _load(search: _searchController.text);
      _message('مشتری ثبت شد.');
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _editCustomer(Customer customer) async {
    final result = await showDialog<CustomerFormResult>(
      context: context,
      builder: (_) => CustomerFormDialog(customer: customer),
    );

    if (result == null) return;

    try {
      await _repository.update(
        customer.copyWith(
          name: result.name,
          phone: result.phone,
          address: result.address,
          notes: result.notes,
        ),
      );
      await _load(search: _searchController.text);
      _message('اطلاعات مشتری ویرایش شد.');
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _openDetails(Customer customer) async {
    await showDialog<void>(
      context: context,
      builder: (_) => CustomerDetailsDialog(
        customer: customer,
        repository: _repository,
        onChanged: () => _load(search: _searchController.text),
      ),
    );
    await _load(search: _searchController.text);
  }

  Widget _customerCard(Customer customer) {
    final hasDebt = customer.balance > 0;

    return Card(
      child: ListTile(
        onTap: () => _openDetails(customer),
        leading: CircleAvatar(
          child: Icon(
            hasDebt ? Icons.account_balance_wallet : Icons.person_outline,
          ),
        ),
        title: Text(
          customer.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          customer.phone.isEmpty ? 'شماره موبایل ثبت نشده' : customer.phone,
        ),
        trailing: SizedBox(
          width: 145,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${SabzinehFormatters.money(customer.balance)} تومان',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: hasDebt ? Colors.red.shade700 : Colors.green.shade700,
                ),
              ),
              Text(hasDebt ? 'بدهکار' : 'بدون بدهی'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('دفتر مشتریان'),
          actions: [
            IconButton(
              onPressed: () => _load(search: _searchController.text),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addCustomer,
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('مشتری جدید'),
        ),
        body: Column(
          children: [
            Card(
              margin: const EdgeInsets.all(12),
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text('مجموع بدهی مشتریان'),
                subtitle: Text('${_customers.where((c) => c.balance > 0).length} مشتری بدهکار'),
                trailing: Text(
                  '${SabzinehFormatters.money(_totalDebt)} تومان',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'جستجوی نام یا شماره موبایل',
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchController.clear();
                      _load();
                    },
                    icon: const Icon(Icons.clear),
                  ),
                ),
                onChanged: (value) => _load(search: value),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _customers.isEmpty
                      ? const Center(child: Text('مشتری‌ای پیدا نشد.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 90),
                          itemCount: _customers.length,
                          itemBuilder: (_, index) => _customerCard(_customers[index]),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomerFormResult {
  final String name;
  final String phone;
  final String address;
  final String notes;

  const CustomerFormResult({
    required this.name,
    required this.phone,
    required this.address,
    required this.notes,
  });
}

class CustomerFormDialog extends StatefulWidget {
  final Customer? customer;

  const CustomerFormDialog({super.key, this.customer});

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.customer?.name ?? '');
    _phone = TextEditingController(text: widget.customer?.phone ?? '');
    _address = TextEditingController(text: widget.customer?.address ?? '');
    _notes = TextEditingController(text: widget.customer?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text(widget.customer == null ? 'ثبت مشتری' : 'ویرایش مشتری'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _name,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'نام مشتری *'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'نام الزامی است' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'شماره موبایل'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _address,
                    decoration: const InputDecoration(labelText: 'آدرس'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _notes,
                    decoration: const InputDecoration(labelText: 'یادداشت'),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;

              Navigator.pop(
                context,
                CustomerFormResult(
                  name: _name.text.trim(),
                  phone: _phone.text.trim(),
                  address: _address.text.trim(),
                  notes: _notes.text.trim(),
                ),
              );
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }
}

class CustomerDetailsDialog extends StatefulWidget {
  final Customer customer;
  final CustomerRepository repository;
  final VoidCallback onChanged;

  const CustomerDetailsDialog({
    super.key,
    required this.customer,
    required this.repository,
    required this.onChanged,
  });

  @override
  State<CustomerDetailsDialog> createState() => _CustomerDetailsDialogState();
}

class _CustomerDetailsDialogState extends State<CustomerDetailsDialog> {
  List<CustomerTransaction> _transactions = [];
  int _balance = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    try {
      final results = await Future.wait([
        widget.repository.getTransactions(widget.customer.id!),
        widget.repository.getBalance(widget.customer.id!),
      ]);

      if (!mounted) return;
      setState(() {
        _transactions = results[0] as List<CustomerTransaction>;
        _balance = results[1] as int;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _date(String value) {
    try {
      return SabzinehFormatters.dateTime(DateTime.parse(value).toLocal());
    } catch (_) {
      return value;
    }
  }

  Future<void> _addDebt() async {
    final result = await showDialog<LedgerEntryResult>(
      context: context,
      builder: (_) => const LedgerEntryDialog(isPayment: false),
    );
    if (result == null) return;

    try {
      await widget.repository.addDebt(
        customerId: widget.customer.id!,
        amount: result.amount,
        description: result.description,
        dueDate: result.dueDate?.toIso8601String(),
      );
      await _load();
      widget.onChanged();
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _addPayment() async {
    final result = await showDialog<LedgerEntryResult>(
      context: context,
      builder: (_) => LedgerEntryDialog(
        isPayment: true,
        currentBalance: _balance,
      ),
    );
    if (result == null) return;

    try {
      await widget.repository.addPayment(
        customerId: widget.customer.id!,
        amount: result.amount,
        description: result.description,
      );
      await _load();
      widget.onChanged();
      _message('پرداخت ثبت شد.');
    } catch (e) {
      _message(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text(widget.customer.name),
        content: SizedBox(
          width: 520,
          child: _loading
              ? const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()),
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.customer.phone.isNotEmpty)
                        Text('موبایل: ${widget.customer.phone}'),
                      if (widget.customer.address.isNotEmpty)
                        Text('آدرس: ${widget.customer.address}'),
                      if (widget.customer.notes.isNotEmpty)
                        Text('یادداشت: ${widget.customer.notes}'),
                      const SizedBox(height: 12),
                      Card(
                        child: ListTile(
                          title: const Text('مانده حساب'),
                          trailing: Text(
                            '${SabzinehFormatters.money(_balance)} تومان',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _balance > 0 ? Colors.red : Colors.green,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _addDebt,
                              icon: const Icon(Icons.add),
                              label: const Text('ثبت بدهی'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _balance > 0 ? _addPayment : null,
                              icon: const Icon(Icons.payments_outlined),
                              label: const Text('ثبت پرداخت'),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      const Text(
                        'گردش حساب',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      if (_transactions.isEmpty)
                        const Text('تراکنشی ثبت نشده است.')
                      else
                        ..._transactions.map((transaction) {
                          final debt = transaction.isDebt;
                          return Card(
                            child: ListTile(
                              leading: Icon(
                                debt ? Icons.arrow_downward : Icons.arrow_upward,
                                color: debt ? Colors.red : Colors.green,
                              ),
                              title: Text(
                                '${debt ? 'بدهی' : 'پرداخت'}: ${SabzinehFormatters.money(transaction.amount)} تومان',
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_date(transaction.createdAt)),
                                  if (transaction.description.isNotEmpty)
                                    Text(transaction.description),
                                  if (transaction.dueDate != null)
                                    Text('سررسید: ${_date(transaction.dueDate!)}'),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }
}

class LedgerEntryResult {
  final int amount;
  final String description;
  final DateTime? dueDate;

  const LedgerEntryResult({
    required this.amount,
    required this.description,
    this.dueDate,
  });
}

class LedgerEntryDialog extends StatefulWidget {
  final bool isPayment;
  final int currentBalance;

  const LedgerEntryDialog({
    super.key,
    required this.isPayment,
    this.currentBalance = 0,
  });

  @override
  State<LedgerEntryDialog> createState() => _LedgerEntryDialogState();
}

class _LedgerEntryDialogState extends State<LedgerEntryDialog> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  DateTime? _dueDate;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _chooseDueDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );

    if (selected != null) {
      setState(() => _dueDate = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isPayment ? 'ثبت پرداخت' : 'ثبت بدهی';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isPayment)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'مانده حساب: ${SabzinehFormatters.money(widget.currentBalance)} تومان',
                    ),
                  ),
                TextField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'مبلغ (تومان)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'توضیحات'),
                ),
                if (!widget.isPayment) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _chooseDueDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      _dueDate == null
                          ? 'انتخاب سررسید (اختیاری)'
                          : 'سررسید: ${_dueDate!.year}/${_dueDate!.month}/${_dueDate!.day}',
                    ),
                  ),
                  if (_dueDate != null)
                    TextButton(
                      onPressed: () => setState(() => _dueDate = null),
                      child: const Text('حذف سررسید'),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () {
              final amount = int.tryParse(
                SabzinehFormatters.toEnglishDigits(_amount.text)
                    .replaceAll(',', '')
                    .trim(),
              );

              if (amount == null || amount <= 0) return;

              if (widget.isPayment && amount > widget.currentBalance) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('پرداخت از مانده حساب بیشتر است.'),
                  ),
                );
                return;
              }

              Navigator.pop(
                context,
                LedgerEntryResult(
                  amount: amount,
                  description: _description.text.trim(),
                  dueDate: _dueDate,
                ),
              );
            },
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }
}
