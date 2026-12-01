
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

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _transactions = [];

  int? _selectedSupplierId;
  int _balance = 0;

  String _paymentMethod = 'cash';
  DateTime? _chequeDueDate;

  bool _loading = true;
  bool _saving = false;

  int _transactionRequestId = 0;
  int _supplierRequestId = 0;

  static const Color _green = Color(0xFF16845B);
  static const Color _background = Color(0xFFF4F7F5);
  static const Color _lightGreen = Color(0xFFE5F4EC);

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

  // تبدیل ارقام فارسی و عربی به انگلیسی
  String _normalizeDigits(String value) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';

    for (int i = 0; i < 10; i++) {
      value = value.replaceAll(persian[i], '$i');
      value = value.replaceAll(arabic[i], '$i');
    }

    return value;
  }

  // تبدیل مبلغ ورودی به عدد
  int? _parseAmount(String value) {
    var text = _normalizeDigits(value.trim());

    text = text.replaceAll(',', '');
    text = text.replaceAll('٬', '');
    text = text.replaceAll(' ', '');
    text = text.replaceAll('تومان', '');
    text = text.replaceAll('ریال', '');

    return int.tryParse(text);
  }

  // دریافت لیست تأمین‌کنندگان و مانده حساب
  Future<void> _loadSuppliers() async {
    if (!mounted) return;

    final requestId = ++_supplierRequestId;

    setState(() => _loading = true);

    try {
      final result = await _db.getSuppliersWithBalances();

      if (!mounted || requestId != _supplierRequestId) return;

      final previousId = _selectedSupplierId;

      final exists = previousId != null &&
          result.any((s) => (s['id'] as num).toInt() == previousId;

      final selectedId = exists
          ? previousId
          : result.isNotEmpty
              ? (result.first['id'] as num).toInt()
              : null;

      setState(() {
        _suppliers = result;
        _selectedSupplierId = selectedId;
        _loading = false;

        if (selectedId == null) {
          _balance = 0;
          _transactions = [];
        } else {
          final selected = result.firstWhere(
            (s) => (s['id'] as num).toInt() == selectedId,
          );

          _balance = (selected['balance'] as num?)?.toInt() ?? 0;
        }
      });

      if (selectedId != null) {
        await _loadSupplierTransactions(selectedId);
      } else {
        _transactionRequestId++;
      }
    } catch (e) {
      if (!mounted || requestId != _supplierRequestId) return;

      setState(() => _loading = false);
      _showMessage('خطا در دریافت تأمین‌کنندگان: $e');
    }
  }

  // دریافت گردش حساب و مانده تازه
  Future<void> _loadSupplierTransactions(int supplierId) async {
    final requestId = ++_transactionRequestId;

    try {
      final transactions = await _db.getSupplierTransactions(supplierId);
      final balance = await _db.getSupplierBalance(supplierId);

      if (!mounted || requestId != _transactionRequestId) return;

      setState(() {
        _transactions = transactions;
        _balance = balance;
      });
    } catch (e) {
      if (!mounted || requestId != _transactionRequestId) return;

      _showMessage('خطا در دریافت گردش حساب: $e');
    }
  }

  // انتخاب تأمین‌کننده
  Future<void> _onSupplierChanged(int? supplierId) async {
    if (supplierId == null || _saving) return;

    final supplier = _suppliers.where(
      (s) => (s['id'] as num).toInt() == supplierId,
    );

    if (supplier.isEmpty) return;

    final selected = supplier.first;

    setState(() {
      _selectedSupplierId = supplierId;
      _balance = (selected['balance'] as num?)?.toInt() ?? 0;
      _transactions = [];
    });

    await _loadSupplierTransactions(supplierId);
  }

  // ثبت پرداخت
  Future<void> _savePayment() async {
    if (_saving) return;

    if (_selectedSupplierId == null) {
      _showMessage('ابتدا تأمین‌کننده را انتخاب کنید.');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final amount = _parseAmount(_amountController.text);

    if (amount == null || amount <= 0) {
      _showMessage('مبلغ پرداخت معتبر نیست.');
      return;
    }

    if (_paymentMethod == 'cheque') {
      if (_chequeNumberController.text.trim().isEmpty ||
          _chequeBankController.text.trim().isEmpty) {
        _showMessage('شماره چک و نام بانک را وارد کنید.');
        return;
      }

      if (_chequeDueDate == null) {
        _showMessage('تاریخ سررسید چک را انتخاب کنید.');
        return;
      }
    }

    setState(() => _saving = true);

    final supplierId = _selectedSupplierId!;

    try {
      // بررسی مجدد بدهی، پیش از ثبت
      final freshBalance = await _db.getSupplierBalance(supplierId);

      if (!mounted) return;

      if (freshBalance <= 0) {
        setState(() {
          _balance = freshBalance;
          _saving = false;
        });

        _showMessage('این تأمین‌کننده بدهی قابل پرداخت ندارد.');
        await _loadSupplierTransactions(supplierId);
        return;
      }

      if (amount > freshBalance) {
        setState(() {
          _balance = freshBalance;
          _saving = false;
        });

        _showMessage(
          'مبلغ پرداخت بیشتر از بدهی فعلی است. '
          'مانده: ${_money(freshBalance)} تومان',
        );

        await _loadSupplierTransactions(supplierId);
        return;
      }

      final now = DateTime.now().toIso8601String();

      // کنترل نهایی مبلغ و چک‌های معوق داخل دیتابیس انجام می‌شود.
      // عملیات درج داخل تراکنش دیتابیس است تا از پرداخت تکراری
      // یا ثبت ناسازگار در صورت خطا جلوگیری شود.
      await _db.addSupplierTransaction({
        'supplierId': supplierId,
        'type': 'payment',
        'amount': amount,
        'description': _descriptionController.text.trim().isEmpty
            ? 'پرداخت بدهی تأمین‌کننده'
            : _descriptionController.text.trim(),
        'dueDate': _paymentMethod == 'cheque'
            ? _chequeDueDate!.toIso8601String()
            : null,
        'paymentMethod': _paymentMethod,
        'chequeNumber': _paymentMethod == 'cheque'
            ? _chequeNumberController.text.trim()
            : null,
        'chequeBank': _paymentMethod == 'cheque'
            ? _chequeBankController.text.trim()
            : null,
        'invoiceId': null,
        'createdAt': now,
      });

      if (!mounted) return;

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

      // دریافت مجدد مانده پس از خطا
      await _loadSupplierTransactions(supplierId);
    }
  }

  // انتخاب تاریخ سررسید چک
  Future<void> _pickChequeDueDate() async {
    if (_saving) return;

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
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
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

      return '${date.year}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.day.toString().padLeft(2, '0')}';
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

  String _chequeStatusLabel(String? status) {
    switch (status) {
      case 'pending':
        return 'در انتظار وصول';
      case 'cleared':
        return 'وصول‌شده';
      case 'returned':
        return 'برگشتی';
      default:
        return '';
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
        actions: [
          IconButton(
            onPressed: _saving ? null : _loadSuppliers,
            icon: const Icon(Icons.refresh),
            tooltip: 'به‌روزرسانی',
          ),
        ],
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
            const Icon(
              Icons.store_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            const Text(
              'هنوز تأمین‌کننده‌ای ثبت نشده است.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'ابتدا از بخش تأمین‌کنندگان یک تأمین‌کننده اضافه کنید.',
              textAlign: TextAlign.center,
            ),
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
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: _saving ? null : _onSupplierChanged,
        ),
      ),
    );
  }

  Widget _balanceCard() {
    final isDebt = _balance > 0;
    final isCredit = _balance < 0;

    return Card(
      elevation: 0,
      color: isDebt ? const Color(0xFFFFF3E0) : _lightGreen,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Text(
              isDebt
                  ? 'بدهی باقی‌مانده'
                  : isCredit
                      ? 'طلب تأمین‌کننده از شما'
                      : 'حساب تسویه شده',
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
                  ? 'مبلغ بدهی (چک‌های در انتظار وصول در بدهی لحاظ نشده‌اند)'
                  : isCredit
                      ? 'حساب شما بستانکار است'
                      : 'در حال حاضر بدهی قابل پرداخت ندارید',
              textAlign: TextAlign.center,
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
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ثبت پرداخت جدید',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                enabled: !_saving && _balance > 0,
                decoration: const InputDecoration(
                  labelText: 'مبلغ پرداخت (تومان)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final amount = _parseAmount(value ?? '');

                  if (amount == null || amount <= 0) {
                    return 'مبلغ معتبر وارد کنید';
                  }

                  if (amount > _balance) {
                    return 'پرداخت بیشتر از بدهی است';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _paymentMethod,
                decoration: const InputDecoration(
                  labelText: 'روش پرداخت',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'cash',
                    child: Text('نقدی'),
                  ),
                  DropdownMenuItem(
                    value: 'cheque',
                    child: Text('چک'),
                  ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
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
                TextFormField(
                  controller: _chequeNumberController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'شماره چک',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (_paymentMethod == 'cheque' &&
                        (value == null || value.trim().isEmpty)) {
                      return 'شماره چک را وارد کنید';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _chequeBankController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'نام بانک',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (_paymentMethod == 'cheque' &&
                        (value == null || value.trim().isEmpty)) {
                      return 'نام بانک را وارد کنید';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickChequeDueDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    _chequeDueDate == null
                        ? 'انتخاب سررسید چک *'
                        : 'سررسید: ${_dateText(_chequeDueDate!.toIso8601String())}',
                  ),
                ),
                if (_chequeDueDate == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'انتخاب تاریخ سررسید الزامی است.',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                enabled: !_saving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'توضیحات (اختیاری)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _saving || _balance <= 0
                      ? null
                      : _savePayment,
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
                  label: Text(
                    _saving ? 'در حال ثبت...' : 'ثبت پرداخت',
                  ),
                ),
              ),
            ],
          ),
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
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (_transactions.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text('گردش حسابی ثبت نشده است.'),
              ),
            ),
          )
        else
          ..._transactions.map((transaction) {
            final type = transaction['type']?.toString() ?? '';
            final amount = (transaction['amount'] as num?)?.toInt() ?? 0;
            final isPayment = type == 'payment';
            final description =
                transaction['description']?.toString() ?? '';
            final date = _dateText(
              transaction['createdAt']?.toString(),
            );
            final method = _paymentLabel(
              transaction['paymentMethod']?.toString(),
            );
            final chequeStatus =
                transaction['chequeStatus']?.toString();
            final isCheque = transaction['paymentMethod'] == 'cheque';

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isPayment
                      ? _lightGreen
                      : const Color(0xFFFFF0DF),
                  child: Icon(
                    isPayment
                        ? Icons.arrow_upward
                        : Icons.shopping_cart_outlined,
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
                    if (isCheque)
                      Text('وضعیت چک: ${_chequeStatusLabel(chequeStatus)}'),
                    if ((transaction['chequeNumber'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Text('شماره چک: ${transaction['chequeNumber']}'),
                    if ((transaction['chequeBank'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Text('بانک: ${transaction['chequeBank']}'),
                    if ((transaction['dueDate'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Text(
                        'سررسید: ${_dateText(transaction['dueDate'].toString())}',
                      ),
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
