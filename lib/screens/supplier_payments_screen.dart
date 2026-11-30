
import 'package:flutter/material.dart';
import '../data/database.dart';

class SupplierPaymentsScreen extends StatefulWidget {
  const SupplierPaymentsScreen({super.key});

  @override
  State<SupplierPaymentsScreen> createState() =>
      _SupplierPaymentsScreenState();
}

class _SupplierPaymentsScreenState extends State<SupplierPaymentsScreen> {
  final AppDatabase _db = AppDatabase.instance;

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _chequeNumberController = TextEditingController();
  final TextEditingController _chequeBankController = TextEditingController();

  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _transactions = [];

  int? _selectedSupplierId;
  int _balance = 0;

  String _paymentMethod = 'cash';
  DateTime? _chequeDueDate;

  bool _loading = true;
  bool _saving = false;

  static const Color _green = Color(0xFF16845B);
  static const Color _background = Color(0xFFF4F7F5);

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _chequeNumberController.dispose();
    _chequeBankController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers() async {
    setState(() => _loading = true);

    try {
      final result = await _db.getSuppliersWithBalances();

      if (!mounted) return;

      setState(() {
        _suppliers = result;
        _loading = false;

        if (_suppliers.isNotEmpty) {
          _selectedSupplierId = (_suppliers.first['id'] as num).toInt();
          _balance =
              (_suppliers.first['balance'] as num?)?.toInt() ?? 0;
        } else {
          _selectedSupplierId = null;
          _balance = 0;
          _transactions = [];
        }
      });

      if (_selectedSupplierId != null) {
        await _loadSupplierTransactions(_selectedSupplierId!);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('خطا در دریافت تأمین‌کنندگان: $e');
    }
  }

  Future<void> _loadSupplierTransactions(int supplierId) async {
    try {
      final transactions = await _db.getSupplierTransactions(supplierId);
      final balance = await _db.getSupplierBalance(supplierId);

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _balance = balance;
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage('خطا در دریافت گردش حساب: $e');
    }
  }

  Future<void> _onSupplierChanged(int? supplierId) async {
    if (supplierId == null) return;

    final supplier = _suppliers.firstWhere(
      (s) => (s['id'] as num).toInt() == supplierId,
    );

    setState(() {
      _selectedSupplierId = supplierId;
      _balance = (supplier['balance'] as num?)?.toInt() ?? 0;
      _transactions = [];
    });

    await _loadSupplierTransactions(supplierId);
  }

  Future<void> _savePayment() async {
    if (_selectedSupplierId == null) {
      _showMessage('ابتدا تأمین‌کننده را انتخاب کنید.');
      return;
    }

    final amount = int.tryParse(
      _amountController.text.replaceAll(',', '').trim(),
    );

    if (amount == null || amount <= 0) {
      _showMessage('مبلغ پرداخت را به‌درستی وارد کنید.');
      return;
    }

    if (_balance <= 0) {
      _showMessage('این تأمین‌کننده بدهی قابل پرداخت ندارد.');
      return;
    }

    if (amount > _balance) {
      _showMessage('مبلغ پرداخت نمی‌تواند بیشتر از بدهی باشد.');
      return;
    }

    if (_paymentMethod == 'cheque') {
      if (_chequeNumberController.text.trim().isEmpty ||
          _chequeBankController.text.trim().isEmpty) {
        _showMessage('شماره چک و نام بانک را وارد کنید.');
        return;
      }
    }

    setState(() => _saving = true);

    try {
      final now = DateTime.now();

      await _db.addSupplierTransaction({
        'supplierId': _selectedSupplierId,
        'type': 'payment',
        'amount': amount,
        'description': _descriptionController.text.trim().isEmpty
            ? 'پرداخت بدهی تأمین‌کننده'
            : _descriptionController.text.trim(),
        'dueDate': _chequeDueDate?.toIso8601String(),
        'paymentMethod': _paymentMethod,
        'chequeNumber': _paymentMethod == 'cheque'
            ? _chequeNumberController.text.trim()
            : null,
        'chequeBank': _paymentMethod == 'cheque'
            ? _chequeBankController.text.trim()
            : null,
        'invoiceId': null,
        'createdAt': now.toIso8601String(),
      });

      _amountController.clear();
      _descriptionController.clear();
      _chequeNumberController.clear();
      _chequeBankController.clear();

      setState(() {
        _chequeDueDate = null;
        _paymentMethod = 'cash';
        _saving = false;
      });

      await _loadSuppliers();

      if (!mounted) return;
      _showMessage('پرداخت با موفقیت ثبت شد.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('ثبت پرداخت ناموفق بود: $e');
    }
  }

  Future<void> _pickChequeDueDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _chequeDueDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
      helpText: 'انتخاب تاریخ سررسید چک',
      cancelText: 'لغو',
      confirmText: 'تأیید',
    );

    if (picked != null && mounted) {
      setState(() => _chequeDueDate = picked);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _money(num value) {
    final number = value.round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < number.length; i++) {
      buffer.write(number[i]);

      final remaining = number.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }

    return buffer.toString();
  }

  String _dateText(String? value) {
    if (value == null || value.isEmpty) return '—';

    try {
      final date = DateTime.parse(value);
      return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return value;
    }
  }

  String _paymentLabel(String? method) {
    switch (method) {
      case 'cash':
        return 'نقدی';
      case 'cheque':
        return 'چکی';
      case 'invoice':
        return 'فاکتور';
      default:
        return method ?? 'نامشخص';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('پرداخت بدهی تأمین‌کنندگان'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _suppliers.isEmpty
              ? _emptySuppliers()
              : RefreshIndicator(
                  onRefresh: _loadSuppliers,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _supplierSelector(),
                      const SizedBox(height: 12),
                      _balanceCard(),
                      const SizedBox(height: 16),
                      _paymentForm(),
                      const SizedBox(height: 20),
                      _historySection(),
                    ],
                  ),
                ),
    );
  }

  Widget _emptySuppliers() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.store_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              'هنوز تأمین‌کننده‌ای ثبت نشده است.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text('ابتدا از بخش تأمین‌کنندگان یک تأمین‌کننده اضافه کنید.'),
          ],
        ),
      ),
    );
  }

  Widget _supplierSelector() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DropdownButtonFormField<int>(
          value: _selectedSupplierId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'انتخاب تأمین‌کننده',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.store_outlined),
          ),
          items: _suppliers.map((supplier) {
            final id = (supplier['id'] as num).toInt();
            final name = supplier['name']?.toString() ?? 'بدون نام';

            return DropdownMenuItem<int>(
              value: id,
              child: Text(name, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: _onSupplierChanged,
        ),
      ),
    );
  }

  Widget _balanceCard() {
    final isDebt = _balance > 0;

    return Card(
      elevation: 0,
      color: isDebt ? const Color(0xFFFFF3E0) : const Color(0xFFE5F4EC),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Text(
              isDebt ? 'بدهی باقی‌مانده' : 'مانده حساب',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              '${_money(_balance.abs())} تومان',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDebt ? Colors.deepOrange : _green,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isDebt
                  ? 'مبلغ قابل پرداخت به تأمین‌کننده'
                  : 'در حال حاضر بدهی قابل پرداخت ندارید',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentForm() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ثبت پرداخت جدید',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'مبلغ پرداخت (تومان)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration: const InputDecoration(
                labelText: 'روش پرداخت',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('نقدی')),
                DropdownMenuItem(value: 'cheque', child: Text('چک')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _paymentMethod = value;
                  if (value == 'cash') {
                    _chequeDueDate = null;
                    _chequeNumberController.clear();
                    _chequeBankController.clear();
                  }
                });
              },
            ),
            if (_paymentMethod == 'cheque') ...[
              const SizedBox(height: 14),
              TextField(
                controller: _chequeNumberController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'شماره چک',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _chequeBankController,
                decoration: const InputDecoration(
                  labelText: 'نام بانک',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickChequeDueDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  _chequeDueDate == null
                      ? 'انتخاب سررسید چک'
                      : 'سررسید: ${_dateText(_chequeDueDate!.toIso8601String())}',
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'توضییحات (اختیاری)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _savePayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'در حال ثبت...' : 'ثبت پرداخت'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'گردش حساب تأمین‌کننده',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
        if (_transactions.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('گردش حسابی ثبت نشده است.')),
            ),
          )
        else
          ..._transactions.map((transaction) {
            final type = transaction['type']?.toString() ?? '';
            final amount = (transaction['amount'] as num?)?.toInt() ?? 0;
            final isPayment = type == 'payment';
            final description =
                transaction['description']?.toString() ?? '';
            final date = _dateText(transaction['createdAt']?.toString());
            final method =
                _paymentLabel(transaction['paymentMethod']?.toString());

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isPayment
                      ? const Color(0xFFE5F4EC)
                      : const Color(0xFFFFF0DF),
                  child: Icon(
                    isPayment ? Icons.arrow_upward : Icons.shopping_cart_outlined,
                    color: isPayment ? _green : Colors.deepOrange,
                  ),
                ),
                title: Text(
                  isPayment ? 'پرداخت' : 'خرید / بدهی',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (description.isNotEmpty) Text(description),
                    Text('$date • $method'),
                    if (transaction['chequeNumber'] != null &&
                        transaction['chequeNumber'].toString().isNotEmpty)
                      Text('شماره چک: ${transaction['chequeNumber']}'),
                    if (transaction['chequeBank'] != null &&
                        transaction['chequeBank'].toString().isNotEmpty)
                      Text('بانک: ${transaction['chequeBank']}'),
                    if (transaction['dueDate'] != null &&
                        transaction['dueDate'].toString().isNotEmpty)
                      Text('سررسید: ${_dateText(transaction['dueDate'])}'),
                  ],
                ),
                trailing: Text(
                  '${isPayment ? '-' : '+'}${_money(amount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isPayment ? _green : Colors.deepOrange,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
