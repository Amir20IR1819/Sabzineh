
import 'package:flutter/material.dart';
import '../data/purchase_repository.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() =>
      _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  final PurchaseRepository _repository = PurchaseRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _invoices = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInvoices() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final result = await _repository.getInvoices(search: _search);

      if (!mounted) return;

      setState(() {
        _invoices = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('خطا در دریافت فاکتورها: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  int _intValue(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    final text = _intValue(value).toString();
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

  String _date(dynamic value) {
    if (value == null) return '-';

    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();

    return '${parsed.year}/'
        '${parsed.month.toString().padLeft(2, '0')}/'
        '${parsed.day.toString().padLeft(2, '0')}';
  }

  int _remaining(Map<String, dynamic> invoice) {
    final total = _intValue(invoice['total']);
    final paid = _intValue(invoice['paidAmount']);

    return (total - paid).clamp(0, total).toInt();
  }

  String _supplierName(Map<String, dynamic> invoice) {
    final name = invoice['supplierName'] ??
        invoice['supplier_name'] ??
        invoice['supplier'];

    if (name == null || name.toString().trim().isEmpty) {
      return 'بدون تأمین‌کننده';
    }

    return name.toString();
  }

  Future<void> _openDetails(Map<String, dynamic> invoice) async {
    final invoiceId = invoice['id'];

    if (invoiceId == null) {
      _showMessage('شناسه فاکتور پیدا نشد.');
      return;
    }

    try {
      final id = (invoiceId as num).toInt();

      final fullInvoice = await _repository.getInvoiceById(id);
      final items = await _repository.getInvoiceItems(id);

      if (!mounted) return;

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        builder: (context) {
          return _PurchaseDetailSheet(
            invoice: fullInvoice ?? invoice,
            items: items,
            money: _money,
            date: _date,
            intValue: _intValue,
          );
        },
      );
    } catch (e) {
      _showMessage('خطا در نمایش جزئیات فاکتور: $e');
    }
  }

  Widget _summaryCard() {
    final total = _invoices.fold<int>(
      0,
      (sum, invoice) => sum + _intValue(invoice['total']),
    );

    final remaining = _invoices.fold<int>(
      0,
      (sum, invoice) => sum + _remaining(invoice),
    );

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _summaryItem(
                'جمع خریدها',
                '${_money(total)} تومان',
                Icons.shopping_bag_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _summaryItem(
                'بدهی خرید',
                '${_money(remaining)} تومان',
                Icons.account_balance_wallet_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(
    String title,
    String value,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF16834A)),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _invoiceCard(Map<String, dynamic> invoice) {
    final total = _intValue(invoice['total']);
    final paid = _intValue(invoice['paidAmount']);
    final remaining = _remaining(invoice);

    String status;
    Color statusColor;

    if (remaining == 0) {
      status = 'تسویه شده';
      statusColor = Colors.green;
    } else if (paid > 0) {
      status = 'تسویه ناقص';
      statusColor = Colors.orange;
    } else {
      status = 'پرداخت نشده';
      statusColor = Colors.red;
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(invoice),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long,
                    color: Color(0xFF16834A),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'فاکتور ${invoice['invoiceNumber'] ?? '-'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('تأمین‌کننده: ${_supplierName(invoice)}'),
              const SizedBox(height: 5),
              Text('تاریخ: ${_date(invoice['invoiceDate'])}'),
              const Divider(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _cardAmount('مبلغ فاکتور', total),
                  ),
                  Expanded(
                    child: _cardAmount('پرداخت‌شده', paid),
                  ),
                  Expanded(
                    child: _cardAmount('مانده', remaining),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.chevron_left),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardAmount(String title, int amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 11),
        ),
        const SizedBox(height: 5),
        Text(
          '${_money(amount)} تومان',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تاریخچه خرید'),
          actions: [
            IconButton(
              tooltip: 'بروزرسانی',
              onPressed: _loadInvoices,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  _search = value.trim();
                  _loadInvoices();
                },
                decoration: InputDecoration(
                  hintText: 'جستجوی شماره فاکتور...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'پاک کردن جستجو',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      _search = '';
                      _loadInvoices();
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            if (!_loading && _invoices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _summaryCard(),
              ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _invoices.isEmpty
                      ? const Center(
                          child: Text('فاکتور خریدی پیدا نشد.'),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadInvoices,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 20),
                            itemCount: _invoices.length,
                            itemBuilder: (context, index) {
                              return _invoiceCard(_invoices[index]);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseDetailSheet extends StatelessWidget {
  final Map<String, dynamic> invoice;
  final List<Map<String, dynamic>> items;
  final String Function(dynamic) money;
  final String Function(dynamic) date;
  final int Function(dynamic) intValue;

  const _PurchaseDetailSheet({
    required this.invoice,
    required this.items,
    required this.money,
    required this.date,
    required this.intValue,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    final total = intValue(invoice['total']);
    final paid = intValue(invoice['paidAmount']);
    final discount = intValue(invoice['discount']);
    final subtotal = intValue(invoice['subtotal']);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        height: screenHeight * 0.88,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'جزئیات فاکتور خرید',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  'شماره فاکتور: ${invoice['invoiceNumber'] ?? '-'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'تأمین‌کننده: ${invoice['supplierName'] ?? invoice['supplier_name'] ?? 'نامشخص'}',
                ),
                Text('تاریخ: ${date(invoice['invoiceDate'])}'),
                if ((invoice['notes']?.toString() ?? '').trim().isNotEmpty)
                  Text('توضییحات: ${invoice['notes']}'),
                const Divider(height: 24),
                const Text(
                  'اقلام فاکتور',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Text('اقلام فاکتور موجود نیست.'),
                        )
                      : ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];

                            final quantity =
                                (item['quantity'] as num?)?.toDouble() ?? 0;
                            final unitPrice =
                                intValue(item['unitPurchasePrice']);
                            final lineTotal = intValue(item['lineTotal']);

                            return Card(
                              child: ListTile(
                                title: Text(
                                  item['productName']?.toString() ?? '',
                                ),
                                subtitle: Text(
                                  '$quantity ${item['unit'] ?? ''} × ${money(unitPrice)} تومان',
                                ),
                                trailing: Text(
                                  '${money(lineTotal)} تومان',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const Divider(),
                _detailRow('جمع اقلام', subtotal, money),
                _detailRow('تخفیف', discount, money),
                _detailRow('مبلغ نهایی', total, money, bold: true),
                _detailRow('پرداخت‌شده', paid, money),
                _detailRow('مانده', total - paid, money, bold: true),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('بستن'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(
    String title,
    int amount,
    String Function(dynamic) money, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
            '${money(amount)} تومان',
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
