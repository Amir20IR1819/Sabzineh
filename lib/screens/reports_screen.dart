
import 'package:flutter/material.dart';

import '../data/sale_repository.dart';
import '../models/sale.dart';
import '../utils/formatters.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final SaleRepository _repository = SaleRepository();

  bool _loading = true;
  List<Sale> _sales = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    try {
      final sales = await _repository.getHistory();
      if (!mounted) return;

      setState(() => _sales = sales);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در دریافت گزارش: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _totalSales => _sales.fold(0, (sum, sale) => sum + sale.total);

  int get _totalPaid => _sales.fold(0, (sum, sale) => sum + sale.paid);

  int get _totalRemaining =>
      _sales.fold(0, (sum, sale) => sum + sale.remaining);

  int get _totalDiscount => _sales.fold(0, (sum, sale) => sum + sale.discount);

  Map<String, int> get _paymentTotals {
    final result = <String, int>{};

    for (final sale in _sales) {
      result[sale.paymentMethod] =
          (result[sale.paymentMethod] ?? 0) + sale.paid;
    }

    return result;
  }

  String _paymentLabel(String method) {
    switch (method) {
      case 'cash':
        return 'نقدی';
      case 'card':
        return 'کارت';
      case 'credit':
        return 'نسیه';
      default:
        return method;
    }
  }

  Future<Map<String, double>> _calculateTopProducts() async {
    final totals = <String, double>{};

    for (final sale in _sales) {
      if (sale.id == null) continue;

      final details = await _repository.getDetails(sale.id!);
      if (details == null) continue;

      for (final item in details.items) {
        totals[item.productName] =
            (totals[item.productName] ?? 0) + item.quantity;
      }
    }

    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Map.fromEntries(sorted.take(10));
  }

  Widget _statCard(String title, int value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 30),
            const SizedBox(height: 12),
            Text(title),
            const SizedBox(height: 8),
            Text(
              SabzinehFormatters.money(value),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Text('تومان'),
          ],
        ),
      ),
    );
  }

  Widget _paymentRow(String method, int amount) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.payment_outlined),
        title: Text(_paymentLabel(method)),
        trailing: Text(
          '${SabzinehFormatters.money(amount)} تومان',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _topProductsWidget() {
    return FutureBuilder<Map<String, double>>(
      future: _calculateTopProducts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final products = snapshot.data ?? {};

        if (products.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('هنوز اطلاعات فروش کالا وجود ندارد.'),
          );
        }

        return Column(
          children: products.entries.map((entry) {
            return Card(
              child: ListTile(
                leading: const Icon(Icons.trending_up),
                title: Text(entry.key),
                trailing: Text(
                  SabzinehFormatters.quantity(entry.value),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }).toList(),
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
          title: const Text('گزارش فروش'),
          actions: [
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              tooltip: 'به‌روزرسانی',
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Text(
                      'خلاصه عملکرد فروشگاه',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 700 ? 2 : 1;

                        return GridView.count(
                          crossAxisCount: columns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: columns == 2 ? 2.2 : 3.0,
                          children: [
                            _statCard(
                              'جمع فروش',
                              _totalSales,
                              Icons.point_of_sale,
                            ),
                            _statCard(
                              'مبلغ دریافتی',
                              _totalPaid,
                              Icons.payments_outlined,
                            ),
                            _statCard(
                              'مانده فاکتورها',
                              _totalRemaining,
                              Icons.account_balance_wallet_outlined,
                            ),
                            _statCard(
                              'تخفیف کل',
                              _totalDiscount,
                              Icons.discount_outlined,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long),
                        title: const Text('تعداد فاکتورها'),
                        trailing: Text(
                          '${_sales.length}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'تفکیک پرداخت‌ها',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (_paymentTotals.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('اطلاعاتی موجود نیست.'),
                        ),
                      )
                    else
                      ..._paymentTotals.entries.map(
                        (entry) => _paymentRow(entry.key, entry.value),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      '۱۰ کالای پرفروش',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    _topProductsWidget(),
                    const SizedBox(height: 24),
                    const Center(
                      child: Text(
                        'گزارش بر اساس فاکتورهای ذخیره‌شده',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
