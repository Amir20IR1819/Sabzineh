
import 'package:flutter/material.dart';

import '../data/database.dart';
import '../data/purchase_repository.dart';
import '../models/purchase.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  final AppDatabase _db = AppDatabase.instance;
  final PurchaseRepository _repository = PurchaseRepository();

  final TextEditingController _invoiceNumberController =
      TextEditingController();
  final TextEditingController _discountController =
      TextEditingController();
  final TextEditingController _paidController =
      TextEditingController();
  final TextEditingController _notesController =
      TextEditingController();

  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _products = [];

  final List<PurchaseItem> _items = [];

  int? _supplierId;
  DateTime _invoiceDate = DateTime.now();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _invoiceNumberController.text =
        'PUR-${DateTime.now().microsecondsSinceEpoch}';

    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final suppliers = await _db.getSuppliers();
      final products = await _db.getProducts();

      if (!mounted) return;

      setState(() {
        _suppliers = suppliers;
        _products = products;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('خطا در دریافت اطلاعات: $e');
    }
  }

  @override
  void dispose() {
    _invoiceNumberController.dispose();
    _discountController.dispose();
    _paidController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // تبدیل اعداد فارسی و عربی به انگلیسی
  String _normalizeDigits(String input) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';

    var result = input;

    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(persian[i], i.toString());
      result = result.replaceAll(arabic[i], i.toString());
    }

    return result;
  }

  // تبدیل متن به عدد اعشاری
  double? _parseDecimal(String input) {
    final normalized = _normalizeDigits(input.trim())
        .replaceAll(',', '')
        .replaceAll('٬', '')
        .replaceAll('٫', '.')
        .replaceAll('،', '')
        .replaceAll(' ', '');

    return double.tryParse(normalized);
  }

  // تبدیل متن به مبلغ صحیح
  int? _parseMoney(String input) {
    final normalized = _normalizeDigits(input.trim())
        .replaceAll(',', '')
        .replaceAll('٬', '')
        .replaceAll('،', '')
        .replaceAll(' ', '');

    return int.tryParse(normalized);
  }

  int get _subtotal {
    return _items.fold<int>(
      0,
      (sum, item) => sum + item.lineTotal,
    );
  }

  int get _rawDiscount => _parseMoney(_discountController.text) ?? 0;

  int get _rawPaid => _parseMoney(_paidController.text) ?? 0;

  int get _discount => _rawDiscount.clamp(0, _subtotal).toInt();

  int get _total => _subtotal - _discount;

  int get _paid => _rawPaid.clamp(0, _total).toInt();

  int get _remaining => _total - _paid;

  String _money(int amount) {
    final value = amount.toString();
    final buffer = StringBuffer();

    for (var i = 0; i < value.length; i++) {
      buffer.write(value[i]);

      final remaining = value.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }

    return buffer.toString();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() => _invoiceDate = picked);
    }
  }

  Future<void> _addProduct() async {
    if (_saving) return;

    if (_products.isEmpty) {
      _showMessage('هنوز کالایی در انبار ثبت نشده است.');
      return;
    }

    final product = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _ProductPickerDialog(
        products: _products,
      ),
    );

    if (product == null || !mounted) return;

    final quantityController = TextEditingController(text: '1');

    final purchasePrice =
        (product['purchasePrice'] as num?)?.toDouble() ?? 0;

    final priceController = TextEditingController(
      text: purchasePrice.toStringAsFixed(0),
    );

    Map<String, double>? result;

    try {
      result = await showDialog<Map<String, double>>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text('افزودن ${product['name'] ?? ''}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'تعداد / وزن',
                    hintText: 'مثلاً 2.5',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'قیمت خرید هر واحد (تومان)',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () {
                  final quantity = _parseDecimal(
                    quantityController.text,
                  );
                  final price = _parseDecimal(
                    priceController.text,
                  );

                  if (quantity == null ||
                      !quantity.isFinite ||
                      quantity <= 0 ||
                      price == null ||
                      !price.isFinite ||
                      price < 0) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('تعداد یا قیمت واردشده معتبر نیست.'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(dialogContext, {
                    'quantity': quantity,
                    'price': price,
                  });
                },
                child: const Text('افزودن'),
              ),
            ],
          );
        },
      );
    } finally {
      quantityController.dispose();
      priceController.dispose();
    }

    if (result == null || !mounted) return;

    final quantity = result['quantity']!;
    final price = result['price']!.round();

    final newItem = PurchaseItem(
      productId: product['id'] as int?,
      productName: product['name']?.toString() ?? '',
      unit: product['unit']?.toString() ?? 'عدد',
      quantity: quantity,
      unitPurchasePrice: price,
      lineTotal: (quantity * price).round(),
    );

    setState(() {
      _items.add(newItem);
    });
  }

  void _removeItem(int index) {
    if (_saving) return;

    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _editItem(int index) async {
    if (_saving) return;

    final item = _items[index];

    final quantityController = TextEditingController(
      text: item.quantity.toString(),
    );

    final priceController = TextEditingController(
      text: item.unitPurchasePrice.toString(),
    );

    Map<String, double>? result;

    try {
      result = await showDialog<Map<String, double>>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text('ویرایش ${item.productName}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'تعداد / وزن',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'قیمت خرید هر واحد (تومان)',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () {
                  final quantity = _parseDecimal(
                    quantityController.text,
                  );
                  final price = _parseDecimal(
                    priceController.text,
                  );

                  if (quantity == null ||
                      !quantity.isFinite ||
                      quantity <= 0 ||
                      price == null ||
                      !price.isFinite ||
                      price < 0) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('مقادیر معتبر نیستند.'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(dialogContext, {
                    'quantity': quantity,
                    'price': price,
                  });
                },
                child: const Text('ذخیره'),
              ),
            ],
          );
        },
      );
    } finally {
      quantityController.dispose();
      priceController.dispose();
    }

    if (result == null || !mounted) return;

    final quantity = result['quantity']!;
    final price = result['price']!.round();

    setState(() {
      _items[index] = item.copyWith(
        quantity: quantity,
        unitPurchasePrice: price,
        lineTotal: (quantity * price).round(),
      );
    });
  }

  Future<void> _saveInvoice() async {
    if (_saving) return;

    final invoiceNumber = _invoiceNumberController.text.trim();

    if (invoiceNumber.isEmpty) {
      _showMessage('شماره فاکتور را وارد کنید.');
      return;
    }

    if (_items.isEmpty) {
      _showMessage('حداقل یک کالا به فاکتور اضافه کنید.');
      return;
    }

    if (_rawDiscount < 0 || _rawDiscount > _subtotal) {
      _showMessage('مبلغ تخفیف معتبر نیست.');
      return;
    }

    if (_rawPaid < 0 || _rawPaid > _total) {
      _showMessage('مبلغ پرداختی معتبر نیست.');
      return;
    }

    setState(() => _saving = true);

    try {
      final invoice = PurchaseInvoice(
        invoiceNumber: invoiceNumber,
        supplierId: _supplierId,
        items: List<PurchaseItem>.from(_items),
        subtotal: _subtotal,
        discount: _discount,
        total: _total,
        paidAmount: _paid,
        paymentMethod: 'cash',
        notes: _notesController.text.trim(),
        invoiceDate: _invoiceDate,
        createdAt: DateTime.now(),
      );

      await _repository.createPurchaseInvoice(invoice);

      if (!mounted) return;

      _showMessage('فاکتور خرید ثبت شد و موجودی به‌روزرسانی شد.');
      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('ثبت فاکتور ناموفق بود: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _moneyRow(
    String title,
    int amount, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '${_money(amount)} تومان',
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ثبت فاکتور خرید'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // اطلاعات فاکتور
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _invoiceNumberController,
                      decoration: const InputDecoration(
                        labelText: 'شماره فاکتور',
                        prefixIcon: Icon(Icons.receipt_long),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      value: _supplierId,
                      decoration: const InputDecoration(
                        labelText: 'تأمین‌کننده (اختیاری)',
                        prefixIcon: Icon(Icons.store),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('خرید بدون تأمین‌کننده'),
                        ),
                        ..._suppliers.map((supplier) {
                          return DropdownMenuItem<int?>(
                            value: supplier['id'] as int,
                            child: Text(
                              supplier['name']?.toString() ?? '',
                            ),
                          );
                        }),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) {
                              setState(() => _supplierId = value);
                            },
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_month),
                      title: const Text('تاریخ فاکتور'),
                      subtitle: Text(
                        '${_invoiceDate.year}/'
                        '${_invoiceDate.month.toString().padLeft(2, '0')}/'
                        '${_invoiceDate.day.toString().padLeft(2, '0')}',
                      ),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: _saving ? null : _selectDate,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // اقلام فاکتور
            Row(
              children: [
                Expanded(
                  child: Text(
                    'اقلام فاکتور',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                FilledButton.icon(
                  onPressed: _saving ? null : _addProduct,
                  icon: const Icon(Icons.add),
                  label: const Text('افزودن کالا'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'هنوز کالایی اضافه نشده است.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              )
            else
              ..._items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;

                return Card(
                  child: ListTile(
                    title: Text(item.productName),
                    subtitle: Text(
                      '${item.quantity} ${item.unit} × '
                      '${_money(item.unitPurchasePrice)} تومان\n'
                      'جمع: ${_money(item.lineTotal)} تومان',
                    ),
                    isThreeLine: true,
                    trailing: SizedBox(
                      width: 100,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'ویرایش',
                            onPressed: _saving
                                ? null
                                : () => _editItem(index),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'حذف',
                            onPressed: _saving
                                ? null
                                : () => _removeItem(index),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                    onTap: _saving ? null : () => _editItem(index),
                  ),
                );
              }),

            const SizedBox(height: 12),

            // محاسبات فاکتور
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _moneyRow('جمع اقلام', _subtotal),
                    TextField(
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                      enabled: !_saving,
                      decoration: const InputDecoration(
                        labelText: 'تخفیف فاکتور (تومان)',
                        prefixIcon: Icon(Icons.discount_outlined),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const Divider(height: 24),
                    _moneyRow('مبلغ نهایی', _total, bold: true),
                    TextField(
                      controller: _paidController,
                      keyboardType: TextInputType.number,
                      enabled: !_saving,
                      decoration: const InputDecoration(
                        labelText: 'پرداخت اولیه (تومان)',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.money),
                          SizedBox(width: 8),
                          Text('روش پرداخت: نقدی'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _moneyRow('پرداخت‌شده', _paid),
                    _moneyRow('مانده فاکتور', _remaining, bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // توضیحات
            TextField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'توضیحات',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // دکمه ذخیره
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveInvoice,
                icon: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving ? 'در حال ثبت...' : 'ثبت فاکتور خرید',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductPickerDialog extends StatefulWidget {
  final List<Map<String, dynamic>> products;

  const _ProductPickerDialog({
    required this.products,
  });

  @override
  State<_ProductPickerDialog> createState() =>
      _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<_ProductPickerDialog> {
  final TextEditingController _searchController =
      TextEditingController();

  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.products.where((product) {
      final name = product['name']?.toString() ?? '';
      final barcode = product['barcode']?.toString() ?? '';

      return name.toLowerCase().contains(_search.toLowerCase()) ||
          barcode.contains(_search);
    }).toList();

    return AlertDialog(
      title: const Text('انتخاب کالا'),
      content: SizedBox(
        width: double.maxFinite,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'نام کالا یا بارکد',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() => _search = value.trim());
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text('کالایی پیدا نشد.'),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final product = filtered[index];

                        return ListTile(
                          title: Text(
                            product['name']?.toString() ?? '',
                          ),
                          subtitle: Text(
                            'موجودی: ${product['stock'] ?? 0} '
                            '${product['unit'] ?? ''}',
                          ),
                          trailing: Text(
                            '${product['purchasePrice'] ?? 0} تومان',
                          ),
                          onTap: () => Navigator.pop(
                            context,
                            product,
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
          onPressed: () => Navigator.pop(context),
          child: const Text('لغو'),
        ),
      ],
    );
  }
}
