
import 'package:flutter/material.dart';
import '../data/product_repository.dart';
import '../models/product.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ProductRepository repository = ProductRepository();
  final TextEditingController searchController = TextEditingController();

  List<Product> products = [];
  List<Product> lowStock = [];

  bool loading = true;
  double stockValue = 0;
  int productCount = 0;
  String selectedCategory = 'همه';

  final List<String> categories = [
    'همه',
    'عمومی',
    'مواد غذایی',
    'نوشیدنی',
    'لبنیات',
    'تنقلات',
    'بهداشتی',
    'شوینده',
    'خواربار',
    'سایر',
  ];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    try {
      final results = await Future.wait([
        repository.getAll(
          search: searchController.text,
          category: selectedCategory,
        ),
        repository.lowStock(),
        repository.count(),
        repository.stockValue(),
      ]);

      if (!mounted) return;

      setState(() {
        products = results[0] as List<Product>;
        lowStock = results[1] as List<Product>;
        productCount = results[2] as int;
        stockValue = results[3] as double;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('خطا در بارگذاری کالاها: $e');
    }
  }

  String money(num value) {
    final number = value.round().toString();
    final chars = number.split('').reversed.toList();
    final output = <String>[];

    for (var i = 0; i < chars.length; i++) {
      output.add(chars[i]);
      if ((i + 1) % 3 == 0 && i + 1 != chars.length) {
        output.add(',');
      }
    }

    return output.reversed.join();
  }

  String quantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> addProduct() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ProductFormDialog(
        categories: categories.where((e) => e != 'همه').toList(),
      ),
    );

    if (result == true) await loadData();
  }

  Future<void> editProduct(Product product) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ProductFormDialog(
        product: product,
        categories: categories.where((e) => e != 'همه').toList(),
      ),
    );

    if (result == true) await loadData();
  }

  Future<void> deleteProduct(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف کالا'),
        content: Text('آیا کالا «${product.name}» حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('خیر'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm != true || product.id == null) return;

    try {
      await repository.delete(product.id!);
      await loadData();
      showMessage('کالا حذف شد');
    } catch (e) {
      showMessage('خطا در حذف کالا: $e');
    }
  }

  Widget statCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget productCard(Product product) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4EE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: Color(0xFF167C52),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.barcode.isEmpty
                        ? 'بدون بارکد • ${product.category}'
                        : '${product.barcode} • ${product.category}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        'فروش: ${money(product.price)} تومان',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'موجودی: ${quantity(product.stock)} ${product.unit}',
                        style: TextStyle(
                          fontSize: 12,
                          color: product.isLowStock
                              ? Colors.red
                              : const Color(0xFF167C52),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') editProduct(product);
                if (value == 'delete') deleteProduct(product);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Text('ویرایش'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('حذف'),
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
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        title: const Text(
          'مدیریت کالا',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addProduct,
        backgroundColor: const Color(0xFF167C52),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('ثبت کالا'),
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth > 600;
                      return GridView.count(
                        crossAxisCount: wide ? 3 : 1,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: wide ? 2.3 : 3.1,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        children: [
                          statCard(
                            'تعداد کالا',
                            productCount.toString(),
                            Icons.inventory_2,
                            Colors.green,
                          ),
                          statCard(
                            'ارزش خرید موجودی',
                            '${money(stockValue)} تومان',
                            Icons.account_balance_wallet,
                            Colors.blue,
                          ),
                          statCard(
                            'کم‌موجودی',
                            lowStock.length.toString(),
                            Icons.warning_amber,
                            Colors.orange,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: searchController,
                    onChanged: (_) => loadData(),
                    decoration: InputDecoration(
                      hintText: 'جستجوی نام کالا یا بارکد',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: () {
                          searchController.clear();
                          loadData();
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: categories.map((category) {
                        final selected = selectedCategory == category;
                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => selectedCategory = category);
                              loadData();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'لیست کالاها (${products.length})',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  const SizedBox(height: 10),
                  if (products.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 50, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('کالایی یافت نشد'),
                        ],
                      ),
                    )
                  else
                    ...products.map(productCard),
                ],
              ),
      ),
    );
  }
}

class ProductFormDialog extends StatefulWidget {
  final Product? product;
  final List<String> categories;

  const ProductFormDialog({
    super.key,
    this.product,
    required this.categories,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final formKey = GlobalKey<FormState>();
  final repository = ProductRepository();

  late final TextEditingController name;
  late final TextEditingController barcode;
  late final TextEditingController price;
  late final TextEditingController packPrice;
  late final TextEditingController packCount;
  late final TextEditingController purchasePrice;
  late final TextEditingController stock;
  late final TextEditingController minStock;

  late String category;
  late String unit;
  late bool isWeighted;

  bool saving = false;

  final units = ['عدد', 'کیلوگرم', 'گرم', 'لیتر', 'متر', 'بسته', 'کارتن'];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    name = TextEditingController(text: p?.name ?? '');
    barcode = TextEditingController(text: p?.barcode ?? '');
    price = TextEditingController(text: p?.price.toString() ?? '0');
    packPrice = TextEditingController(text: p?.packPrice.toString() ?? '0');
    packCount = TextEditingController(text: p?.packCount.toString() ?? '1');
    purchasePrice =
        TextEditingController(text: p?.purchasePrice.toString() ?? '0');
    stock = TextEditingController(text: p?.stock.toString() ?? '0');
    minStock = TextEditingController(text: p?.minStock.toString() ?? '0');
    category = p?.category ?? 'عمومی';
    unit = p?.unit ?? 'عدد';
    isWeighted = p?.isWeighted ?? false;
  }

  @override
  void dispose() {
    name.dispose();
    barcode.dispose();
    price.dispose();
    packPrice.dispose();
    packCount.dispose();
    purchasePrice.dispose();
    stock.dispose();
    minStock.dispose();
    super.dispose();
  }

  int number(TextEditingController controller) {
    return int.tryParse(controller.text.replaceAll(',', '').trim()) ?? 0;
  }

  double decimal(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  Widget input(
    TextEditingController controller,
    String label, {
    bool requiredField = false,
    bool decimalInput = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        if (requiredField && (value == null || value.trim().isEmpty)) {
          return 'این فیلد الزامی است';
        }
        if (value != null && value.trim().isNotEmpty) {
          final parsed = decimalInput
              ? double.tryParse(value.trim())
              : int.tryParse(value.trim());
          if (parsed == null) return 'عدد معتبر وارد کنید';
          if (parsed < 0) return 'عدد منفی مجاز نیست';
        }
        return null;
      },
    );
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);

    final now = DateTime.now();
    final old = widget.product;

    final product = Product(
      id: old?.id,
      name: name.text.trim(),
      barcode: barcode.text.trim(),
      category: category,
      unit: unit,
      price: number(price),
      packPrice: number(packPrice),
      packCount: number(packCount),
      purchasePrice: number(purchasePrice),
      stock: decimal(stock),
      minStock: decimal(minStock),
      isWeighted: isWeighted,
      isActive: old?.isActive ?? true,
      imagePath: old?.imagePath,
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      if (old == null) {
        await repository.add(product);
      } else {
        await repository.update(product);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ذخیره ناموفق: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'ثبت کالای جدید' : 'ویرایش کالا'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'نام کالا *'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'نام کالا را وارد کنید' : null,
                ),
                TextFormField(
                  controller: barcode,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'بارکد'),
                ),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'دسته‌بندی'),
                  items: widget.categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => category = v);
                  },
                ),
                DropdownButtonFormField<String>(
                  value: unit,
                  decoration: const InputDecoration(labelText: 'واحد فروش'),
                  items: units
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => unit = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('کالای وزنی / اعشاری'),
                  value: isWeighted,
                  onChanged: (v) => setState(() => isWeighted = v),
                ),
                input(price, 'قیمت فروش (تومان)', requiredField: true),
                input(purchasePrice, 'قیمت خرید (تومان)'),
                input(stock, 'موجودی فعلی', decimalInput: true),
                input(minStock, 'حد هشدار موجودی', decimalInput: true),
                input(packPrice, 'قیمت بسته'),
                input(packCount, 'تعداد داخل بسته'),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context, false),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ذخیره'),
        ),
      ],
    );
  }
}
