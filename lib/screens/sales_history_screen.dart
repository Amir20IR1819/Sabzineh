
import 'package:flutter/material.dart';

import '../data/sale_repository.dart';
import '../models/sale.dart';
import '../utils/formatters.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final SaleRepository _repository = SaleRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Sale> _sales = [];
  bool _loading = true;
  int _todayTotal = 0;
  int _todayCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({String search = ''}) async {
    setState(() => _loading = true);

    try {
      final results = await Future.wait([
        _repository.getHistory(search: search),
        _repository.salesTotalToday(),
        _repository.salesCountToday(),
      ]);

      if (!mounted) return;

      setState(() {
        _sales = results[0] as List<Sale>;
        _todayTotal = results[1] as int;
        _todayCount = results[2] as int;
      });
    } catch (e) {
      if (mounted) {
        _showMessage('خطا در بارگذاری تاریخچه فروش: $e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _dateLabel(String value) {
    try {
      final date = DateTime.parse(value).toLocal();
      return SabzinehFormatters.dateTime(date);
    } catch (_) {
      return value;
    }
  }

  Future<void> _openSale(Sale sale) async {
    if (sale.id == null) {
      _showMessage('شناسه فاکتور معتبر نیست.');
      return;
    }

    try {
      final details = await _repository.getDetails(sale.id!);
      if (!mounted || details == null) return;

      await showDialog<void>(
        context: context,
        builder: (context) => SaleDetailsDialog(sale: details),
      );
    } catch (e) {
      _showMessage('خطا در دریافت جزئیات فاکتور: $e');
    }
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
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

  Widget _saleCard(Sale sale) {
    return Card(
      child: ListTile(
        onTap: () => _openSale(sale),
        leading: CircleAvatar(
          child: Icon(
            sale.hasDebt ? Icons.account_balance_wallet : Icons.receipt_long,
          ),
        ),
        title: Text(
          sale.invoiceNumber,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sale.customerName?.trim().isNotEmpty == true
                  ? sale.customerName!
                  : 'مشتری نقدی / ثبت‌نشده',
            ),
            Text(_dateLabel(sale.createdAt)),
            const SizedBox(height: 4),
            Text(
              'پرداخت: ${SabzinehFormatters.money(sale.paid)} تومان'
              '  •  مانده: ${SabzinehFormatters.money(sale.remaining)} تومان',
            ),
          ],
        ),
        trailing: SizedBox(
          width: 115,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${SabzinehFormatters.money(sale.total)} تومان',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                sale.hasDebt ? 'بدهکار' : 'تسویه',
                style: TextStyle(
                  color: sale.hasDebt ? Colors.orange.shade800 : Colors.green,
                ),
              ),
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
          title: const Text('تاریخچه فروش'),
          actions: [
            IconButton(
              onPressed: () => _loadData(search: _searchController.text),
              icon: const Icon(Icons.refresh),
              tooltip: 'بارگذاری مجدد',
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 550) {
                    return Column(
                      children: [
                        _statCard(
                          title: 'فروش امروز',
                          value: '${SabzinehFormatters.money(_todayTotal)} تومان',
                          icon: Icons.payments_outlined,
                        ),
                        _statCard(
                          title: 'تعداد فاکتور امروز',
                          value: '$_todayCount',
                          icon: Icons.receipt_long,
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          title: 'فروش امروز',
                          value: '${SabzinehFormatters.money(_todayTotal)} تومان',
                          icon: Icons.payments_outlined,
                        ),
                      ),
                      Expanded(
                        child: _statCard(
                          title: 'تعداد فاکتور امروز',
                          value: '$_todayCount',
                          icon: Icons.receipt_long,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'شماره فاکتور یا نام مشتری...',
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchController.clear();
                      _loadData();
                    },
                    icon: const Icon(Icons.clear),
                  ),
                ),
                onChanged: (value) => _loadData(search: value),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _sales.isEmpty
                      ? const Center(child: Text('فاکتوری پیدا نشد.'))
                      : RefreshIndicator(
                          onRefresh: () => _loadData(search: _searchController.text),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: _sales.length,
                            itemBuilder: (context, index) =>
                                _saleCard(_sales[index]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class SaleDetailsDialog extends StatelessWidget {
  final Sale sale;

  const SaleDetailsDialog({
    super.key,
    required this.sale,
  });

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

  String _dateLabel(String value) {
    try {
      return SabzinehFormatters.dateTime(DateTime.parse(value).toLocal());
    } catch (_) {
      return value;
    }
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    int value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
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

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('جزئیات فاکتور'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('شماره: ${sale.invoiceNumber}'),
                Text('تاریخ: ${_dateLabel(sale.createdAt)}'),
                Text('مشتری: ${sale.customerName ?? 'ثبت نشده'}'),
                Text('روش پرداخت: ${_paymentLabel(sale.paymentMethod)}'),
                const Divider(height: 24),
                const Text(
                  'اقلام فاکتور',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (sale.items.isEmpty)
                  const Text('ردیفی برای این فاکتور ثبت نشده است.')
                else
                  ...sale.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${SabzinehFormatters.quantity(item.quantity)} ${item.unit}'
                            ' × ${SabzinehFormatters.money(item.unitPrice)} تومان',
                          ),
                          if (item.discount > 0)
                            Text(
                              'تخفیف: ${SabzinehFormatters.money(item.discount)} تومان',
                            ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${SabzinehFormatters.money(item.total)} تومان',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const Divider(height: 24),
                _summaryRow(context, 'جمع کالاها', sale.subtotal),
                _summaryRow(context, 'تخفیف کل', sale.discount),
                _summaryRow(context, 'مبلغ نهایی', sale.total, bold: true),
                _summaryRow(context, 'پرداخت شده', sale.paid),
                _summaryRow(context, 'مانده', sale.remaining, bold: true),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }
}
