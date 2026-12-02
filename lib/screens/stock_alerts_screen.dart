
import 'package:flutter/material.dart';

import '../data/product_repository.dart';
import '../models/product.dart';
import '../utils/formatters.dart';

class StockAlertsScreen extends StatefulWidget {
  const StockAlertsScreen({super.key});

  @override
  State<StockAlertsScreen> createState() => _StockAlertsScreenState();
}

class _StockAlertsScreenState extends State<StockAlertsScreen> {
  final ProductRepository _repository = ProductRepository();

  List<Product> _products = [];
  bool _loading = true;
  String _filter = 'all';

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() => _loading = true);

    try {
      final result = await _repository.getAll();

      if (!mounted) return;

      setState(() {
        _products = result.where((p) => p.isActive).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
    }
  }

  List<Product> get _outOfStock =>
      _products.where((p) => p.stock <= 0).toList();

  List<Product> get _lowStock => _products
      .where((p) => p.stock > 0 && p.stock <= p.minStock)
      .toList();

  List<Product> get _healthyStock =>
      _products.where((p) => p.stock > p.minStock).toList();

  List<Product> get _filteredProducts {
    switch (_filter) {
      case 'out':
        return _outOfStock;
      case 'low':
        return _lowStock;
      case 'healthy':
        return _healthyStock;
      default:
        return [..._outOfStock, ..._lowStock]
          ..sort((a, b) => a.stock.compareTo(b.stock));
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final criticalCount = _outOfStock.length;
    final lowCount = _lowStock.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('هشدار موجودی'),
          actions: [
            IconButton(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              tooltip: 'بروزرسانی',
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _summaryCard(
                            title: 'ناموجود',
                            value: criticalCount.toString(),
                            icon: Icons.remove_shopping_cart,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _summaryCard(
                            title: 'رو به اتمام',
                            value: lowCount.toString(),
                            icon: Icons.warning_amber,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _summaryCard(
                            title: 'موجودی مناسب',
                            value: _healthyStock.length.toString(),
                            icon: Icons.check_circle_outline,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'فیلتر کالاها',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _filterChip('all', 'نیاز به رسیدگی'),
                        _filterChip('out', 'ناموجود'),
                        _filterChip('low', 'رو به اتمام'),
                        _filterChip('healthy', 'مناسب'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_filteredProducts.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 48,
                                color: Colors.green.shade600,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'کالایی در این دسته وجود ندارد',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ..._filteredProducts.map(_productCard),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 8,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    return FilterChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _productCard(Product product) {
    final isOut = product.stock <= 0;
    final color = isOut ? Colors.red : Colors.orange;
    final status = isOut ? 'ناموجود' : 'موجودی کم';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(
            isOut ? Icons.remove_shopping_cart : Icons.warning_amber,
            color: color,
          ),
        ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '$status • حداقل موجودی: ${SabzinehFormatters.quantity(product.minStock)} ${product.unit}',
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              SabzinehFormatters.quantity(product.stock),
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              product.unit,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
