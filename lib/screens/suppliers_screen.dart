
import 'package:flutter/material.dart';
import '../data/database.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final AppDatabase _db = AppDatabase.instance;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _suppliers = [];
  bool _loading = true;
  int _totalDebt = 0;
  int _loadRequestId = 0;

  static const Color _green = Color(0xFF18864B);
  static const Color _lightGreen = Color(0xFFEAF6EE);

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_search);
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    _loadData();
  }

  String _normalizeDigits(String value) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';

    for (int i = 0; i < 10; i++) {
      value = value.replaceAll(persian[i], '$i');
      value = value.replaceAll(arabic[i], '$i');
    }

    return value;
  }

  int? _parseAmount(String value) {
    var text = _normalizeDigits(value.trim());

    text = text.replaceAll(',', '');
    text = text.replaceAll('٬', '');
    text = text.replaceAll(' ', '');
    text = text.replaceAll('تومان', '');
    text = text.replaceAll('ریال', '');

    return int.tryParse(text);
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    final requestId = ++_loadRequestId;
    setState(() => _loading = true);

    try {
      final suppliers = await _db.getSuppliersWithBalances();
      final debt = await _db.getTotalSupplierDebt();

      final search = _normalizeDigits(_searchController.text.trim());

      final filtered = search.isEmpty
          ? suppliers
          : suppliers.where((s) {
              final name = (s['name'] ?? '').toString();
              final phone = _normalizeDigits(
                (s['phone'] ?? '').toString(),
              );
              return name.contains(search) || phone.contains(search);
            }).toList();

      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        _suppliers = filtered;
        _totalDebt = debt;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _loadRequestId) return;

      setState(() => _loading = false);
      _message('خطا در دریافت اطلاعات: $e');
    }
  }

  String _money(num value) {
    final text = value.round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);

      final remaining = text.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }

    return buffer.toString();
  }

  String _date(String? value) {
    if (value == null || value.isEmpty) return '—';

    try {
      final parsed = DateTime.parse(value);
      return '${parsed.year}/'
          '${parsed.month.toString().padLeft(2, '0')}/'
          '${parsed.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return value;
    }
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showSupplierForm({Map<String, dynamic>? supplier}) async {
    final nameController = TextEditingController(
      text: supplier?['name']?.toString() ?? '',
    );
    final phoneController = TextEditingController(
      text: supplier?['phone']?.toString() ?? '',
    );
    final addressController = TextEditingController(
      text: supplier?['address']?.toString() ?? '',
    );
    final notesController = TextEditingController(
      text: supplier?['notes']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            supplier == null
                ? 'تأمین‌کننده جدید'
                : 'ویرایش تأمین‌کننده',
          ),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'نام تأمین‌کننده *',
                        prefixIcon: Icon(Icons.store_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'نام را وارد کنید';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'شماره تلفن',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: addressController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'آدرس',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'توضیحات',
                        prefixIcon: Icon(Icons.notes_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      );

      if (result != true || !mounted) return;

      final now = DateTime.now().toIso8601String();

      final data = <String, dynamic>{
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'address': addressController.text.trim(),
        'notes': notesController.text.trim(),
        'updatedAt': now,
      };

      try {
        if (supplier == null) {
          data['isActive'] = 1;
          data['createdAt'] = now;
          await _db.insertSupplier(data);
          _message('تأمین‌کننده ثبت شد');
        } else {
          await _db.updateSupplier(supplier['id'] as int, data);
          _message('اطلاعات ویرایش شد');
        }

        await _loadData();
      } catch (e) {
        _message('ذخیره انجام نشد: $e');
      }
    } finally {
      nameController.dispose();
      phoneController.dispose();
      addressController.dispose();
      notesController.dispose();
    }
  }

  Future<void> _showSupplierDetails(
    Map<String, dynamic> supplier,
  ) async {
    final supplierId = (supplier['id'] as num).toInt();

    try {
      final initialTransactions = await _db.getSupplierTransactions(supplierId);
      final initialBalance = await _db.getSupplierBalance(supplierId);

      if (!mounted) return;

      var transactions = initialTransactions;
      var currentBalance = initialBalance;

      showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(supplier['name']?.toString() ?? 'تأمین‌کننده'),
              content: SizedBox(
                width: 520,
                height: 440,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((supplier['phone'] ?? '').toString().isNotEmpty)
                      Text('تلفن: ${supplier['phone']}'),
                    if ((supplier['address'] ?? '').toString().isNotEmpty)
                      Text('آدرس: ${supplier['address']}'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _lightGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('مانده حساب'),
                          const SizedBox(height: 4),
                          Text(
                            '${_money(currentBalance.abs())} تومان',
                            style: TextStyle(
                              color: currentBalance > 0
                                  ? Colors.deepOrange
                                  : _green,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          Text(
                            currentBalance > 0
                                ? 'بدهی شما به تأمین‌کننده'
                                : currentBalance < 0
                                    ? 'طلب شما از تأمین‌کننده'
                                    : 'حساب تسویه شده',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'گردش حساب',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            if (currentBalance <= 0) {
                              _message('این تأمین‌کننده بدهی ندارد');
                              return;
                            }

                            await _showPaymentDialog(
                              supplier,
                              currentBalance,
                            );

                            if (!mounted) return;

                            try {
                              final updatedTransactions =
                                  await _db.getSupplierTransactions(
                                supplierId,
                              );
                              final updatedBalance =
                                  await _db.getSupplierBalance(supplierId);

                              setDialogState(() {
                                transactions = updatedTransactions;
                                currentBalance = updatedBalance;
                              });

                              await _loadData();
                            } catch (e) {
                              _message('به‌روزرسانی حساب ناموفق بود: $e');
                            }
                          },
                          icon: const Icon(Icons.payment),
                          label: const Text('پرداخت'),
                        ),
                      ],
                    ),
                    const Divider(),
                    Expanded(
                      child: transactions.isEmpty
                          ? const Center(
                              child: Text('هنوز تراکنشی ثبت نشده'),
                            )
                          : ListView.separated(
                              itemCount: transactions.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final t = transactions[index];
                                final isPurchase = t['type'] == 'purchase';
                                final amount =
                                    (t['amount'] as num?)?.toInt() ?? 0;
                                final method =
                                    t['paymentMethod']?.toString() ?? 'cash';
                                final cheque =
                                    (t['chequeNumber'] ?? '').toString();
                                final bank =
                                    (t['chequeBank'] ?? '').toString();

                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    backgroundColor: isPurchase
                                        ? const Color(0xFFFFF0DF)
                                        : _lightGreen,
                                    child: Icon(
                                      isPurchase
                                          ? Icons.shopping_cart_outlined
                                          : Icons.payments_outlined,
                                      color: isPurchase
                                          ? Colors.orange.shade800
                                          : _green,
                                    ),
                                  ),
                                  title: Text(
                                    isPurchase
                                        ? 'خرید / فاکتور'
                                        : 'پرداخت',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _date(
                                          t['createdAt']?.toString(),
                                        ),
                                      ),
                                      if ((t['description'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        Text(
                                          t['description'].toString(),
                                        ),
                                      if (!isPurchase &&
                                          method == 'cheque')
                                        Text(
                                          'چک: $cheque | بانک: $bank',
                                        ),
                                      if ((t['dueDate'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        Text(
                                          'سررسید: ${_date(t['dueDate'].toString())}',
                                        ),
                                    ],
                                  ),
                                  trailing: Text(
                                    '${isPurchase ? '+' : '-'}${_money(amount)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isPurchase
                                          ? Colors.orange.shade800
                                          : _green,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('بستن'),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _showSupplierForm(supplier: supplier);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('ویرایش'),
                ),
              ],
            );
          },
        ),
      );
    } catch (e) {
      if (mounted) {
        _message('دریافت جزئیات تأمین‌کننده ناموفق بود: $e');
      }
    }
  }

  Future<void> _showPaymentDialog(
    Map<String, dynamic> supplier,
    int balance,
  ) async {
    if (balance <= 0) {
      _message('این تأمین‌کننده بدهی ندارد');
      return;
    }

    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    final chequeController = TextEditingController();
    final bankController = TextEditingController();

    String method = 'cash';
    DateTime? dueDate;
    final formKey = GlobalKey<FormState>();

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('ثبت پرداخت به تأمین‌کننده'),
            content: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('بدهی فعلی: ${_money(balance)} تومان'),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'مبلغ پرداخت (تومان)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final amount = _parseAmount(value ?? '');

                          if (amount == null || amount <= 0) {
                            return 'مبلغ معتبر وارد کنید';
                          }

                          if (amount > balance) {
                            return 'پرداخت از بدهی بیشتر است';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: method,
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
                        onChanged: (value) {
                          setDialogState(() {
                            method = value ?? 'cash';
                            if (method == 'cash') {
                              dueDate = null;
                              chequeController.clear();
                              bankController.clear();
                            }
                          });
                        },
                      ),
                      if (method == 'cheque') ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: chequeController,
                          decoration: const InputDecoration(
                            labelText: 'شماره چک',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (method == 'cheque' &&
                                (value == null ||
                                    value.trim().isEmpty)) {
                              return 'شماره چک را وارد کنید';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: bankController,
                          decoration: const InputDecoration(
                            labelText: 'نام بانک',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (method == 'cheque' &&
                                (value == null ||
                                    value.trim().isEmpty)) {
                              return 'نام بانک را وارد کنید';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          icon: const Icon(
                            Icons.calendar_month_outlined,
                          ),
                          label: Text(
                            dueDate == null
                                ? 'انتخاب تاریخ سررسید چک'
                                : 'سررسید: ${_date(dueDate!.toIso8601String())}',
                          ),
                          onPressed: () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: dialogContext,
                              initialDate: dueDate ?? now,
                              firstDate: DateTime(now.year - 5),
                              lastDate: DateTime(now.year + 10),
                            );

                            if (picked != null) {
                              setDialogState(() => dueDate = picked);
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'توضیحات (اختیاری)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;

                  if (method == 'cheque' && dueDate == null) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('سررسید چک را انتخاب کنید'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(dialogContext, true);
                },
                child: const Text('ثبت پرداخت'),
              ),
            ],
          ),
        ),
      );

      if (saved != true || !mounted) return;

      final amount = _parseAmount(amountController.text);

      if (amount == null || amount <= 0) {
        _message('مبلغ پرداخت معتبر نیست');
        return;
      }

      // بررسی مجدد بدهی، چون ممکن است در این فاصله تغییر کرده باشد.
      final supplierId = (supplier['id'] as num).toInt();
      final freshBalance = await _db.getSupplierBalance(supplierId);

      if (!mounted) return;

      if (freshBalance <= 0 || amount > freshBalance) {
        _message(
          'مانده حساب تغییر کرده است. مبلغ پرداخت را دوباره بررسی کنید.',
        );
        await _loadData();
        return;
      }

      final data = <String, dynamic>{
        'supplierId': supplierId,
        'type': 'payment',
        'amount': amount,
        'description': descriptionController.text.trim().isEmpty
            ? 'پرداخت بدهی تأمین‌کننده'
            : descriptionController.text.trim(),
        'paymentMethod': method,
        'chequeNumber':
            method == 'cheque' ? chequeController.text.trim() : null,
        'chequeBank':
            method == 'cheque' ? bankController.text.trim() : null,
        'dueDate': method == 'cheque'
            ? dueDate!.toIso8601String()
            : null,
        'invoiceId': null,
        'createdAt': DateTime.now().toIso8601String(),
      };

      try {
        await _db.addSupplierTransaction(data);
        _message('پرداخت ثبت شد');
      } catch (e) {
        _message('ثبت پرداخت ناموفق بود: $e');
      }
    } finally {
      amountController.dispose();
      descriptionController.dispose();
      chequeController.dispose();
      bankController.dispose();
    }
  }

  Future<void> _deactivateSupplier(
    Map<String, dynamic> supplier,
  ) async {
    try {
      final supplierId = (supplier['id'] as num).toInt();
      final balance = await _db.getSupplierBalance(supplierId);

      if (!mounted) return;

      if (balance != 0) {
        _message('ابتدا حساب تأمین‌کننده را تسویه کنید');
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('غیرفعال‌سازی تأمین‌کننده'),
          content: Text('آیا ${supplier['name']} غیرفعال شود؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('لغو'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('غیرفعال کن'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;

      await _db.deleteSupplier(supplierId);
      await _loadData();
      _message('تأمین‌کننده غیرفعال شد');
    } catch (e) {
      _message('غیرفعال‌سازی انجام نشد: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تأمین‌کنندگان'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'به‌روزرسانی',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSupplierForm(),
        icon: const Icon(Icons.add),
        label: const Text('تأمین‌کننده جدید'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const ListView(
                physics: AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 300,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _lightGreen,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.account_balance_wallet,
                              color: _green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'مجموع بدهی به تأمین‌کنندگان',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${_money(_totalDebt)} تومان',
                            style: const TextStyle(
                              color: _green,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'جستجوی نام یا شماره تلفن...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                onPressed: () => _searchController.clear(),
                                icon: const Icon(Icons.clear),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _suppliers.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Icon(
                                  Icons.store_outlined,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                              ),
                              SizedBox(height: 12),
                              Center(
                                child: Text('تأمین‌کننده‌ای پیدا نشد'),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              12,
                              0,
                              12,
                              90,
                            ),
                            itemCount: _suppliers.length,
                            itemBuilder: (context, index) {
                              final supplier = _suppliers[index];
                              final balance =
                                  (supplier['balance'] as num?)?.toInt() ?? 0;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  onTap: () =>
                                      _showSupplierDetails(supplier),
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: _lightGreen,
                                    child: const Icon(
                                      Icons.store_outlined,
                                      color: _green,
                                    ),
                                  ),
                                  title: Text(
                                    supplier['name']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if ((supplier['phone'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        Text(
                                          supplier['phone'].toString(),
                                        ),
                                      const SizedBox(height: 4),
                                      Text(
                                        balance > 0
                                            ? 'بدهکار: ${_money(balance)} تومان'
                                            : balance < 0
                                                ? 'بستانکار: ${_money(balance.abs())} تومان'
                                                : 'تسویه شده',
                                        style: TextStyle(
                                          color: balance > 0
                                              ? Colors.red.shade700
                                              : _green,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showSupplierForm(
                                          supplier: supplier,
                                        );
                                      } else if (value == 'deactivate') {
                                        _deactivateSupplier(supplier);
                                      } else if (value == 'payment') {
                                        _showPaymentDialog(
                                          supplier,
                                          balance,
                                        );
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem<String>(
                                        value: 'edit',
                                        child: Text('ویرایش'),
                                      ),
                                      const PopupMenuItem<String>(
                                        value: 'payment',
                                        child: Text('ثبت پرداخت'),
                                      ),
                                      const PopupMenuItem<String>(
                                        value: 'deactivate',
                                        child: Text('غیرفعال‌سازی'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
