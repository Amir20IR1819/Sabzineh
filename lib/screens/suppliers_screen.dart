import 'package:flutter/material.dart';
import '../models/supplier.dart';
import '../data/supplier_repository.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final SupplierRepository _repo = SupplierRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Supplier> _suppliers = [];
  bool _loading = true;

  String _money(num value) {
    return value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
    _searchController.addListener(_loadSuppliers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final data = await _repo.getAll(search: _searchController.text.trim());
      if (!mounted) return;

      setState(() {
        _suppliers = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('خطا در دریافت تأمین‌کنندگان: $e');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _showSupplierForm({Supplier? supplier}) async {
    final name = TextEditingController(text: supplier?.name ?? '');
    final phone = TextEditingController(text: supplier?.phone ?? '');
    final address = TextEditingController(text: supplier?.address ?? '');
    final notes = TextEditingController(text: supplier?.notes ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(supplier == null ? 'تأمین‌کننده جدید' : 'ویرایش تأمین‌کننده'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'نام تأمین‌کننده *',
                      prefixIcon: Icon(Icons.store_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'شماره تلفن',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: address,
                    decoration: const InputDecoration(
                      labelText: 'آدرس',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notes,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'توضیحات',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('انصراف'),
              ),
              FilledButton(
                onPressed: () {
                  if (name.text.trim().isEmpty) return;
                  Navigator.pop(context, true);
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        );
      },
    );

    if (result == true && name.text.trim().isNotEmpty) {
      final now = DateTime.now().toIso8601String();

      final map = <String, dynamic>{
        'id': supplier?.id,
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'address': address.text.trim(),
        'notes': notes.text.trim(),
        'isActive': 1,
        'createdAt': supplier?.createdAt ?? now,
        'updatedAt': now,
      };

      try {
        final model = Supplier.fromMap(map);

        if (supplier == null) {
          await _repo.add(model);
          _message('تأمین‌کننده ثبت شد');
        } else {
          await _repo.update(model);
          _message('اطلاعات تأمین‌کننده ویرایش شد');
        }

        await _loadSuppliers();
      } catch (e) {
        _message('خطا در ذخیره: $e');
      }
    }

    name.dispose();
    phone.dispose();
    address.dispose();
    notes.dispose();
  }

  Future<void> _showPaymentDialog(Supplier supplier) async {
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    final chequeNumberController = TextEditingController();
    final chequeBankController = TextEditingController();

    String paymentMethod = 'cash';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text('ثبت پرداخت - ${supplier.name}'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'مبلغ پرداخت (تومان)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: paymentMethod,
                        decoration: const InputDecoration(labelText: 'روش پرداخت'),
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
                          if (value != null) {
                            setDialogState(() => paymentMethod = value);
                          }
                        },
                      ),
                      if (paymentMethod == 'cheque') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: chequeNumberController,
                          decoration: const InputDecoration(
                            labelText: 'شماره چک',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: chequeBankController,
                          decoration: const InputDecoration(
                            labelText: 'نام بانک',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'شرح پرداخت (اختیاری)',
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('انصراف'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final amount = double.tryParse(
                        amountController.text.replaceAll(',', '').trim(),
                      );

                      if (amount == null || amount <= 0) {
                        return;
                      }

                      if (paymentMethod == 'cheque' &&
                          (chequeNumberController.text.trim().isEmpty ||
                              chequeBankController.text.trim().isEmpty)) {
                        return;
                      }

                      Navigator.pop(context, true);
                    },
                    child: const Text('ثبت پرداخت'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result == true) {
      final amount = double.tryParse(amountController.text.trim());

      if (amount != null && amount > 0) {
        try {
          await _repo.recordPayment(
            supplierId: supplier.id!,
            amount: amount,
            description: descriptionController.text.trim(),
            paymentMethod: paymentMethod,
            chequeNumber: paymentMethod == 'cheque'
                ? chequeNumberController.text.trim()
                : null,
            chequeBank: paymentMethod == 'cheque'
                ? chequeBankController.text.trim()
                : null,
          );

          _message('پرداخت ثبت شد');
          await _loadSuppliers();
        } catch (e) {
          _message('خطا در ثبت پرداخت: $e');
        }
      }
    }

    amountController.dispose();
    descriptionController.dispose();
    chequeNumberController.dispose();
    chequeBankController.dispose();
  }

  Future<void> _showTransactions(Supplier supplier) async {
    try {
      final transactions = await _repo.getTransactions(supplier.id!);
      final balance = await _repo.getBalance(supplier.id!);

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.82,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            supplier.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'مانده حساب: ${_money(balance)} تومان',
                            style: TextStyle(
                              color: balance > 0 ? Colors.red : Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: transactions.isEmpty
                          ? const Center(child: Text('تراکنشی ثبت نشده'))
                          : ListView.builder(
                              itemCount: transactions.length,
                              itemBuilder: (context, index) {
                                final tx = transactions[index];
                                final purchase = tx.type == 'purchase';
                                final date = DateTime.tryParse(tx.createdAt);

                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: purchase
                                        ? Colors.orange.withValues(alpha: 0.12)
                                        : Colors.green.withValues(alpha: 0.12),
                                    child: Icon(
                                      purchase
                                          ? Icons.shopping_cart_outlined
                                          : Icons.payment_outlined,
                                      color: purchase
                                          ? Colors.orange
                                          : Colors.green,
                                    ),
                                  ),
                                  title: Text(
                                    purchase ? 'خرید / بدهی' : 'پرداخت',
                                  ),
                                  subtitle: Text(
                                    [
                                      if (tx.description.isNotEmpty)
                                        tx.description,
                                      if (date != null)
                                        '${date.year}/${date.month}/${date.day}',
                                      if (tx.chequeNumber != null &&
                                          tx.chequeNumber!.isNotEmpty)
                                        'چک: ${tx.chequeNumber}',
                                      if (tx.chequeBank != null &&
                                          tx.chequeBank!.isNotEmpty)
                                        'بانک: ${tx.chequeBank}',
                                    ].join(' • '),
                                  ),
                                  trailing: Text(
                                    '${purchase ? '+' : '-'}${_money(tx.amount)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: purchase
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      _message('خطا در دریافت تاریخچه: $e');
    }
  }

  Future<void> _confirmDeactivate(Supplier supplier) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('غیرفعال‌کردن تأمین‌کننده'),
          content: Text('آیا می‌خواهی «${supplier.name}» را غیرفعال کنی؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('لغو'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('غیرفعال کن'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        await _repo.deactivate(supplier.id!);
        _message('تأمین‌کننده غیرفعال شد');
        await _loadSuppliers();
      } catch (e) {
        _message(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Widget _supplierCard(Supplier supplier) {
    return FutureBuilder<dynamic>(
      future: _repo.getBalance(supplier.id!),
      builder: (context, snapshot) {
        final balance = snapshot.data ?? 0;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.green.withValues(alpha: 0.12),
                      child: const Icon(
                        Icons.store,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            supplier.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (supplier.phone.isNotEmpty)
                            Text(
                              supplier.phone,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showSupplierForm(supplier: supplier);
                        } else if (value == 'history') {
                          _showTransactions(supplier);
                        } else if (value == 'deactivate') {
                          _confirmDeactivate(supplier);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('ویرایش اطلاعات'),
                        ),
                        PopupMenuItem(
                          value: 'history',
                          child: Text('گردش حساب'),
                        ),
                        PopupMenuItem(
                          value: 'deactivate',
                          child: Text('غیرفعال کردن'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: balance > 0
                        ? Colors.red.withValues(alpha: 0.06)
                        : Colors.green.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Text('مانده حساب'),
                      const Spacer(),
                      Text(
                        '${_money(balance)} تومان',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: balance > 0 ? Colors.red : Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showTransactions(supplier),
                        icon: const Icon(Icons.receipt_long),
                        label: const Text('گردش حساب'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _showPaymentDialog(supplier),
                        icon: const Icon(Icons.payment),
                        label: const Text('ثبت پرداخت'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تأمین‌کنندگان'),
          actions: [
            IconButton(
              onPressed: _loadSuppliers,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showSupplierForm(),
          icon: const Icon(Icons.add),
          label: const Text('تأمین‌کننده جدید'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'جستجوی نام یا تلفن...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => _searchController.clear(),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _suppliers.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.store_outlined, size: 64, color: Colors.grey),
                              SizedBox(height: 12),
                              Text('هنوز تأمین‌کننده‌ای ثبت نشده'),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadSuppliers,
                          child: ListView.builder(
                            padding: const EdgeInsets.only(bottom: 100),
                            itemCount: _suppliers.length,
                            itemBuilder: (context, index) =>
                                _supplierCard(_suppliers[index]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
