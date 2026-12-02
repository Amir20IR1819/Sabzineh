
import '../models/sale.dart';
import 'database.dart';

class SaleRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<Sale> createSale({
    required List<SaleItem> items,
    String? customerName,
    int? customerId,
    String? dueDate,
    int discount = 0,
    required int paid,
    String paymentMethod = 'cash',
  }) async {
    if (items.isEmpty) {
      throw Exception('فاکتور خالی است. ابتدا کالا اضافه کنید.');
    }

    if (discount < 0 || paid < 0) {
      throw Exception('مبلغ تخفیف یا پرداخت نامعتبر است.');
    }

    if (customerId != null && customerId <= 0) {
      throw Exception('مشتری انتخاب‌شده نامعتبر است.');
    }

    for (final item in items) {
      if (item.quantity <= 0 || item.unitPrice < 0 || item.discount < 0) {
        throw Exception('اطلاعات یکی از کالاها نامعتبر است.');
      }

      if (item.discount > item.grossTotal) {
        throw Exception('تخفیف یک کالا از مبلغ آن بیشتر است.');
      }

      if (item.productId != null) {
        final product = await _db.getProductById(item.productId!);

        final isActiveValue = product?['isActive'];
        final isActive = isActiveValue == true ||
            isActiveValue == 1;

        if (product == null || !isActive) {
          throw Exception('کالای ${item.productName} در دسترس نیست.');
        }

        final stock =
            (product['stock'] as num?)?.toDouble() ?? 0;

        if (item.quantity > stock) {
          throw Exception(
            'موجودی ${item.productName} کافی نیست. موجودی: $stock',
          );
        }
      }
    }

    final subtotal = items.fold<int>(
      0,
      (sum, item) => sum + item.grossTotal,
    );

    final itemDiscounts = items.fold<int>(
      0,
      (sum, item) => sum + item.discount,
    );

    final combinedDiscount = itemDiscounts + discount;

    if (combinedDiscount > subtotal) {
      throw Exception('مجموع تخفیف از مبلغ فاکتور بیشتر است.');
    }

    final total = subtotal - combinedDiscount;

    if (paid > total) {
      throw Exception('مبلغ پرداختی نمی‌تواند بیشتر از مبلغ فاکتور باشد.');
    }

    final remaining = total - paid;

    if (remaining > 0 && customerId == null) {
      throw Exception(
        'برای فروش نسیه یا پرداخت ناقص، مشتری را انتخاب کنید.',
      );
    }

    final now = DateTime.now();

    final normalizedCustomerName = customerName?.trim();

    final invoiceNumber =
        'SZ-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}-'
        '${now.millisecond.toString().padLeft(3, '0')}';

    final sale = Sale(
      invoiceNumber: invoiceNumber,
      customerName: normalizedCustomerName == null ||
              normalizedCustomerName.isEmpty
          ? null
          : normalizedCustomerName,
      subtotal: subtotal,
      discount: combinedDiscount,
      total: total,
      paid: paid,
      paymentMethod: paymentMethod,
      createdAt: now.toIso8601String(),
      items: items,
    );

    await _db.insertSale(
      sale.toMap()..remove('id'),
      items.map((item) => item.toMap()).toList(),
    );

    if (remaining > 0 && customerId != null) {
      await _db.addCustomerTransaction({
        'customerId': customerId,
        'type': 'debt',
        'amount': remaining,
        'description': 'بدهی فاکتور $invoiceNumber',
        'dueDate': dueDate,
        'createdAt': now.toIso8601String(),
      });
    }

    return sale;
  }

  Future<List<Sale>> getHistory({String search = ''}) async {
    final rows = await _db.getSales(search: search);
    return rows.map((row) => Sale.fromMap(row)).toList();
  }

  Future<Sale?> getDetails(int saleId) async {
    final saleRow = await _db.getSaleById(saleId);

    if (saleRow == null) return null;

    final itemRows = await _db.getSaleItems(saleId);
    final items = itemRows.map((row) => SaleItem.fromMap(row)).toList();

    return Sale.fromMap(saleRow, items: items);
  }

  Future<int> salesTotalToday() => _db.getSalesTotalToday();

  Future<int> salesCountToday() => _db.getSalesCountToday();
}
