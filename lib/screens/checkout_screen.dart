
import 'package:flutter/material.dart';

import '../data/product_repository.dart';
import '../data/sale_repository.dart';
import '../models/product.dart';
import '../models/sale.dart';
import '../utils/formatters.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final ProductRepository _productsRepo = ProductRepository();
  final SaleRepository _salesRepo = SaleRepository();

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _paidController = TextEditingController();

  List<Product> _products = [];
  List<SaleItem> _cart = [];

  String _paymentMethod = 'cash';
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _paidController.text = '0';
    _discountController.text = '0';
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customerController.dispose();
    _discountController.dispose();
    _paidController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts({String search = ''}) async {
    setState(() => _loading = true);

    try {
      final result = await _productsRepo.getAll(search: search);
      if (!mounted) return;
      setState(() => _products = result);
    } catch (e) {
      _showMessage('خطا در دریافت کالاها: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _subtotal => _cart.fold<int>(
        0,
        (sum, item) => sum + item.grossTotal,
      );

  int get _itemDiscount => _cart.fold<int>(
        0,
        (sum, item) => sum + item.discount,
      );

  int get _invoiceDiscount {
    return int.tryParse(
          SabzinehFormatters.toEnglishDigits(_discountController.text)
              .replaceAll(',', '')
              .trim(),
        ) ??
        0;
  }

  int get _total {
    final result = _subtotal - _itemDiscount - _invoiceDiscount;
    return result < 0 ? 0 : result;
  }

  int get _paid {
    return int.tryParse(
          SabzinehFormatters.toEnglishDigits(_paidController.text)
              .replaceAll(',', '')
              .trim(),
        ) ??
        0;
  }

  int get _remaining => _total - _paid;

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _addProduct(Product product) {
    if (product.stock <= 0) {
      _showMessage('موجودی این کالا تمام شده است.');
      return;
    }

    final index = _cart.indexWhere(
      (item) => item.productId == product.id,
    );

    if (index >= 0) {
      final existing = _cart[index];
      final newQuantity = existing.quantity + 1;

      if (newQuantity > product.stock) {
        _showMessage('موجودی کافی نیست.');
        return;
      }

      setState(() {
        _cart[index] = existing.copyWith(quantity: newQuantity);
      });
    } else {
      setState(() {
        _cart = [
          ..._cart,
          SaleItem(
            productId: product.id,
            productName: product.name,
            unit: product.unit,
            quantity: 1,
            unitPrice: product.price,
            isWeighted: product.isWeighted,
          ),
        ];
      }
    }
  }

  void _changeQuantity(int index, double change) {
    final item = _cart[index];
    final newQuantity = item.quantity + change;

    if (newQuantity <= 0) {
      _removeItem(index);
      return;
    }

    if (item.productId != null) {
      final product = _products.where((p) => p.id == item.productId);
      if (product.isNotEmpty && newQuantity > product.first.stock) {
        _showMessage('موجودی کافی نیست.');
        return;
      }
    }

    setState(() {
      _cart[index] = item.copyWith(quantity: newQuantity);
    });
  }

  void _removeItem(int index) {
    setState(() {
      _cart.removeAt(index);
    });
  }

  Future<void> _addCustomItem() async {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final quantityController = TextEditingController(text: '1');

    final result = await showDialog<SaleItem>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('کالای آزاد / مبلغ دلخواه'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'عنوان',
                    hintText: 'مثلاً مبلغ متفرقه',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'قیمت واحد (تومان)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'تعداد',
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
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final price = int.tryParse(
                  SabzinehFormatters.toEnglishDigits(priceController.text)
                      .replaceAll(',', ''),
                );
                final quantity = double.tryParse(
                  SabzinehFormatters.toEnglishDigits(quantityController.text),
                );

                if (name.isEmpty || price == null || price < 0 ||
                    quantity == null || quantity <= 0) {
                  return;
                }

                Navigator.pop(
                  context,
                  SaleItem(
                    productName: name,
                    unit: 'عدد',
                    quantity: quantity,
                    unitPrice: price,
                  ),
                );
              },
              child: const Text('افزودن'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    priceController.dispose();
    quantityController.dispose();

    if (result != null && mounted) {
      setState(() => _cart = [..._cart, result]);
    }
  }

  Future<void> _completeSale() async {
    if (_cart.isEmpty) {
      _showMessage('فاکتور خالی است.');
      return;
    }

    if (_invoiceDiscount < 0 || _invoiceDiscount > _subtotal - _itemDiscount) {
      _showMessage('مبلغ تخفیف نامعتبر است.');
      return;
    }

    if (_paid < 0 || _paid > _total) {
      _showMessage('مبلغ پرداختی نامعتبر است.');
      return;
    }

    setState(() => _saving = true);

    try {
      final sale = await _salesRepo.createSale(
        items: List<SaleItem>.from(_cart),
        customerName: _customerController.text,
        discount: _invoiceDiscount,
        paid: _paid,
        paymentMethod: _paymentMethod,
      );

      if (!mounted) return;

      setState(() {
        _cart.clear();
        _customerController.clear();
        _discountController.text = '0';
        _paidController.text = '0';
      });

      _showSaleSuccess(sale);
      await _loadProducts(search: _searchController.text);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSaleSuccess(Sale sale) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('فروش ثبت شد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('شماره فاکتور: ${sale.invoiceNumber}'),
            const SizedBox(height: 8),
            Text('مبلغ کل: ${SabzinehFormatters.money(sale.total)} تومان'),
            Text('پرداخت: ${SabzinehFormatters.money(sale.paid)} تومان'),
            Text('مانده: ${SabzinehFormatters.money(sale.remaining)} تومان'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
  }

  Widget _moneyText(String title, int value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          Text(
            '${SabzinehFormatters.money(value)} تومان',
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _productTile(Product product) {
    return Card(
      child: ListTile(
        title: Text(product.name),
        subtitle: Text(
          '${SabzinehFormatters.money(product.price)} تومان'
          ' • موجودی: ${SabzinehFormatters.quantity(product.stock)} ${product.unit}',
        ),
        trailing: IconButton(
          onPressed: () => _addProduct(product),
          icon: const Icon(Icons.add_circle, color: Colors.green),
          tooltip: 'افزودن به فاکتور',
        ),
        onTap: () => _addProduct(product),
      ),
    );
  }

  Widget _cartTile(int index) {
    final item = _cart[index];
    final step = item.isWeighted ? 0.1 : 1.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.productName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => _removeItem(index),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),
            Text(
              '${SabzinehFormatters.money(item.unitPrice)} تومان × '
              '${SabzinehFormatters.quantity(item.quantity)} ${item.unit}',
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  onPressed: () => _changeQuantity(index, -step),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  SabzinehFormatters.quantity(item.quantity),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => _changeQuantity(index, step),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const Spacer(),
                Text(
                  '${SabzinehFormatters.money(item.total)} تومان',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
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
          title: const Text('صندوق فروش'),
          actions: [
            IconButton(
              onPressed: _addCustomItem,
              icon: const Icon(Icons.add_box_outlined),
              tooltip: 'کالای آزاد',
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'جستجوی کالا یا بارکد...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: () {
                        _searchController.clear();
                        _loadProducts();
                      },
                      icon: const Icon(Icons.clear),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (value) => _loadProducts(search: value),
                ),
              ),
              SizedBox(
                height: 170,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _products.isEmpty
                        ? const Center(child: Text('کالایی پیدا نشد'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            itemCount: _products.length,
                            itemBuilder: (context, index) =>
                                _productTile(_products[index]),
                          ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _cart.isEmpty
                    ? const Center(
                        child: Text('فاکتور خالی است؛ کالا اضافه کنید.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: _cart.length,
                        itemBuilder: (context, index) => _cartTile(index),
                      ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: const [
                    BoxShadow(
                      blurRadius: 6,
                      color: Colors.black12,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _moneyText('جمع کالاها', _subtotal),
                    _moneyText('تخفیف کالاها', _itemDiscount),
                    TextField(
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'تخفیف فاکتور (تومان)',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    _moneyText('مبلغ نهایی', _total, bold: true),
                    TextField(
                      controller: _customerController,
                      decoration: const InputDecoration(
                        labelText: 'نام مشتری (اختیاری)',
                        isDense: true,
                      ),
                    ),
                    TextField(
                      controller: _paidController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'مبلغ پرداخت شده (تومان)',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'روش پرداخت',
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('نقدی')),
                        DropdownMenuItem(value: 'card', child: Text('کارت')),
                        DropdownMenuItem(value: 'credit', child: Text('نسیه')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _paymentMethod = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    _moneyText(
                      _remaining >= 0 ? 'مانده پرداخت' : 'اضافه پرداخت',
                      _remaining.abs(),
                      bold: true,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _completeSale,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.point_of_sale),
                        label: Text(_saving ? 'در حال ثبت...' : 'ثبت فروش'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
