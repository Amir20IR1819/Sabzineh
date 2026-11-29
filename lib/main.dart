
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

import 'data/database.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SabzinehApp());
}

String money(num value) {
  return NumberFormat('#,##0', 'en_US').format(value);
}

class SabzinehApp extends StatelessWidget {
  const SabzinehApp({super.key});

  static const green = Color(0xFF13865B);
  static const darkGreen = Color(0xFF07543A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سبزینه',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [
        Locale('fa'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF4F7F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F7F5),
          foregroundColor: darkGreen,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedPage = 0;
  int productCount = 0;
  List<Map<String, Object?>> products = [];
  bool loading = true;
  String search = '';

  final pages = const [
    'داشبورد',
    'کالاها',
    'صندوق فروش',
    'مشتریان',
    'شرکت‌ها',
    'انبار',
    'کارمندان',
    'گزارش‌ها',
    'تنظیمات',
  ];

  final icons = const [
    Icons.dashboard_rounded,
    Icons.inventory_2_rounded,
    Icons.point_of_sale_rounded,
    Icons.people_rounded,
    Icons.local_shipping_rounded,
    Icons.warehouse_rounded,
    Icons.badge_rounded,
    Icons.bar_chart_rounded,
    Icons.settings_rounded,
  ];

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  Future<void> loadProducts() async {
    try {
      final data = await AppDatabase.instance.getProducts();
      if (!mounted) return;

      setState(() {
        products = data;
        productCount = data.length;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('خطا در دریافت کالاها: $e');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<Map<String, Object?>> get filteredProducts {
    if (search.trim().isEmpty) return products;

    final query = search.trim().toLowerCase();
    return products.where((product) {
      final name = (product['name'] ?? '').toString().toLowerCase();
      final barcode = (product['barcode'] ?? '').toString();
      final category = (product['category'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
          barcode.contains(query) ||
          category.contains(query);
    }).toList();
  }

  Future<void> openProductForm([
    Map<String, Object?>? product,
  ]) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductDialog(product: product),
    );

    if (result == true) {
      await loadProducts();
    }
  }

  Future<void> deleteProduct(Map<String, Object?> product) async {
    final id = product['id'] as int;
    final name = product['name'].toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف کالا'),
        content: Text('آیا از حذف "$name" مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('خیر'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await AppDatabase.instance.deleteProduct(id);
      await loadProducts();
      showMessage('کالا حذف شد');
    } catch (e) {
      showMessage('حذف کالا ناموفق بود: $e');
    }
  }

  Widget dashboard() {
    final totalStock = products.fold<double>(
      0,
      (sum, item) => sum + ((item['stock'] as num?)?.toDouble() ?? 0),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'خوش آمدید',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'مدیریت فروشگاه در یک نگاه',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              statCard(
                'تعداد کالاها',
                money(productCount),
                Icons.inventory_2_rounded,
              ),
              statCard(
                'مجموع موجودی',
                money(totalStock),
                Icons.warehouse_rounded,
              ),
              statCard(
                'فروش امروز',
                '0',
                Icons.point_of_sale_rounded,
              ),
              statCard(
                'بدهی مشتریان',
                '0',
                Icons.account_balance_wallet_rounded,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'دسترسی سریع',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              quickButton('ثبت کالای جدید', Icons.add_box, () {
                openProductForm();
              }),
              quickButton('مشاهده کالاها', Icons.inventory, () {
                setState(() => selectedPage = 1);
              }),
              quickButton('صندوق فروش', Icons.point_of_sale, () {
                setState(() => selectedPage = 2);
              }),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(Icons.tips_and_updates_outlined,
                      color: SabzinehApp.green, size: 32),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'سبزینه؛ مدیریت ساده‌تر، فروش دقیق‌تر.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget statCard(String title, String value, IconData icon) {
    return SizedBox(
      width: 230,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 28, color: SabzinehApp.green),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget quickButton(String title, IconData icon, VoidCallback action) {
    return FilledButton.tonalIcon(
      onPressed: action,
      icon: Icon(icon),
      label: Text(title),
    );
  }

  Widget productPage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (value) => setState(() => search = value),
                  decoration: const InputDecoration(
                    hintText: 'جستجوی نام، دسته یا بارکد کالا...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => openProductForm(),
                icon: const Icon(Icons.add),
                label: const Text('کالای جدید'),
              ),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : filteredProducts.isEmpty
                  ? const Center(child: Text('کالایی پیدا نشد'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: filteredProducts.length,
                      itemBuilder: (context, index) {
                        final p = filteredProducts[index];
                        final stock = (p['stock'] as num?)?.toDouble() ?? 0;
                        final unit = p['unit'] ?? 'عدد';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFE4F3EA),
                              child: const Icon(
                                Icons.shopping_basket_rounded,
                                color: SabzinehApp.green,
                              ),
                            ),
                            title: Text(
                              p['name'].toString(),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'قیمت: ${money((p['price'] as num?) ?? 0)}'
                                '  •  موجودی: ${money(stock)} $unit'
                                '\nبارکد: ${p['barcode'] ?? 'ندارد'}'
                                '\nدسته: ${p['category'] ?? 'بدون دسته'}',
                              ),
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') openProductForm(p);
                                if (value == 'delete') deleteProduct(p);
                              },
                              itemBuilder: (context) => const [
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
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget placeholderPage(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 72, color: SabzinehApp.green),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('این بخش در مراحل بعدی توسعه فعال می‌شود.'),
        ],
      ),
    );
  }

  Widget pageBody() {
    switch (selectedPage) {
      case 0:
        return dashboard();
      case 1:
        return productPage();
      default:
        return placeholderPage(pages[selectedPage], icons[selectedPage]);
    }
  }

  Widget sideMenu() {
    return Container(
      width: 230,
      color: Colors.white,
      child: Column(
        children: [
          const SizedBox(height: 24),
          const Icon(Icons.eco_rounded, size: 48, color: SabzinehApp.green),
          const SizedBox(height: 8),
          const Text(
            'سبزینه',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Text('مدیریت سوپرمارکت'),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.builder(
              itemCount: pages.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                child: ListTile(
                  selected: selectedPage == index,
                  selectedTileColor: const Color(0xFFE4F3EA),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(
                    icons[index],
                    color: selectedPage == index
                        ? SabzinehApp.green
                        : Colors.grey.shade700,
                  ),
                  title: Text(pages[index]),
                  onTap: () => setState(() => selectedPage = index),
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('نسخه 1.0.0', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 800;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(pages[selectedPage]),
          actions: [
            IconButton(
              tooltip: 'اعلان‌ها',
              onPressed: () => showMessage('فعلاً اعلان جدیدی وجود ندارد'),
              icon: const Icon(Icons.notifications_outlined),
            ),
            IconButton(
              tooltip: 'تازه‌سازی',
              onPressed: loadProducts,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: Row(
          children: [
            if (wide) sideMenu(),
            Expanded(child: pageBody()),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: selectedPage < 5 ? selectedPage : 0,
                onDestinationSelected: (i) => setState(() => selectedPage = i,
                ),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_rounded),
                    label: 'خانه',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.inventory_2_rounded),
                    label: 'کالاها',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.point_of_sale_rounded),
                    label: 'صندوق',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.people_rounded),
                    label: 'مشتری',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.more_horiz),
                    label: 'بیشتر',
                  ),
                ],
              ),
      ),
    );
  }
}

class ProductDialog extends StatefulWidget {
  final Map<String, Object?>? product;

  const ProductDialog({super.key, this.product});

  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController barcode;
  late final TextEditingController category;
  late final TextEditingController unit;
  late final TextEditingController price;
  late final TextEditingController packPrice;
  late final TextEditingController packCount;
  late final TextEditingController stock;

  bool saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    name = TextEditingController(text: p?['name']?.toString() ?? '');
    barcode = TextEditingController(text: p?['barcode']?.toString() ?? '');
    category = TextEditingController(text: p?['category']?.toString() ?? '');
    unit = TextEditingController(text: p?['unit']?.toString() ?? 'عدد');
    price = TextEditingController(text: p?['price']?.toString() ?? '');
    packPrice = TextEditingController(text: p?['packPrice']?.toString() ?? '');
    packCount = TextEditingController(text: p?['packCount']?.toString() ?? '1');
    stock = TextEditingController(text: p?['stock']?.toString() ?? '0');
  }

  @override
  void dispose() {
    name.dispose();
    barcode.dispose();
    category.dispose();
    unit.dispose();
    price.dispose();
    packPrice.dispose();
    packCount.dispose();
    stock.dispose();
    super.dispose();
  }

  int parseInt(String value) {
    return int.tryParse(value.replaceAll(',', '').trim()) ?? 0;
  }

  double parseDouble(String value) {
    return double.tryParse(value.replaceAll(',', '').trim()) ?? 0;
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);

    try {
      final code = barcode.text.trim();
      if (code.isNotEmpty) {
        final existing = await AppDatabase.instance.findByBarcode(code);
        if (existing != null && existing['id'] != widget.product?['id']) {
          if (!mounted) return;
          setState(() => saving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('این بارکد قبلاً ثبت شده است')),
          );
          return;
        }
      }

      final data = <String, Object?>{
        'name': name.text.trim(),
        'barcode': code.isEmpty ? null : code,
        'category': category.text.trim(),
        'unit': unit.text.trim().isEmpty ? 'عدد' : unit.text.trim(),
        'price': parseInt(price.text),
        'packPrice': parseInt(packPrice.text),
        'packCount': parseInt(packCount.text).clamp(1, 999999),
        'stock': parseDouble(stock.text),
        'createdAt': widget.product?['createdAt'] ??
            DateTime.now().toIso8601String(),
      };

      if (widget.product == null) {
        await AppDatabase.instance.addProduct(data);
      } else {
        await AppDatabase.instance.updateProduct(
          widget.product!['id'] as int,
          data,
        );
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ذخیره ناموفق: $e')),
      );
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool required = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (value) =>
                value == null || value.trim().isEmpty ? 'این فیلد الزامی است' : null
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'ثبت کالای جدید' : 'ویرایش کالا'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                field('نام کالا', name, required: true),
                field('بارکد', barcode),
                field('دسته‌بندی', category),
                field('واحد (عدد، کیلو، لیتر...)', unit),
                field('قیمت فروش تکی', price,
                    required: true, keyboard: TextInputType.number),
                field('قیمت بسته', packPrice,
                    keyboard: TextInputType.number),
                field('تعداد در بسته', packCount,
                    keyboard: TextInputType.number),
                field('موجودی فعلی', stock,
                    keyboard: const TextInputType.numberWithOptions(decimal: true)),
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
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ذخیره'),
        ),
      ],
    );
  }
}
