
import '../models/purchase.dart';
import 'database.dart';

class PurchaseRepository {
  final AppDatabase _db = AppDatabase.instance;

  /// ثبت فاکتور خرید و ورود کالا به انبار
  ///
  /// paymentDueDate: تاریخ سررسید پرداخت
  /// chequeNumber: شماره چک
  /// chequeBank: بانک چک
  Future<int> createPurchaseInvoice(
    PurchaseInvoice invoice, {
    String? paymentDueDate,
    String? chequeNumber,
    String? chequeBank,
  }) async {
    if (invoice.invoiceNumber.trim().isEmpty) {
      throw ArgumentError('شماره فاکتور خرید وارد نشده است.');
    }

    if (invoice.items.isEmpty) {
      throw ArgumentError('فاکتور باید حداقل یک کالا داشته باشد.');
    }

    if (invoice.discount < 0) {
      throw ArgumentError('تخفیف نمی‌تواند منفی باشد.');
    }

    // محاسبه مجدد مبلغ اقلام
    int subtotal = 0;
    final preparedItems = <Map<String, dynamic>>[];

    for (final item in invoice.items) {
      if (item.quantity <= 0) {
        throw ArgumentError('تعداد کالا باید بیشتر از صفر باشد.');
      }

      if (item.unitPurchasePrice < 0) {
        throw ArgumentError('قیمت خرید نمی‌تواند منفی باشد.');
      }

      final lineTotal = (item.quantity * item.unitPurchasePrice).round();

      subtotal += lineTotal;

      preparedItems.add({
        'productId': item.productId,
        'productName': item.productName,
        'unit': item.unit,
        'quantity': item.quantity,
        'unitPurchasePrice': item.unitPurchasePrice,
        'lineTotal': lineTotal,
      });
    }

    if (invoice.discount > subtotal) {
      throw ArgumentError('تخفیف نمی‌تواند از مبلغ کل کالاها بیشتر باشد.');
    }

    final total = subtotal - invoice.discount;

    if (invoice.paidAmount < 0 || invoice.paidAmount > total) {
      throw ArgumentError('مبلغ پرداختی معتبر نیست.');
    }

    if (invoice.paymentMethod == 'cheque' && invoice.paidAmount > 0) {
      if (chequeNumber == null || chequeNumber.trim().isEmpty) {
        throw ArgumentError('شماره چک را وارد کنید.');
      }

      if (chequeBank == null || chequeBank.trim().isEmpty) {
        throw ArgumentError('نام بانک چک را وارد کنید.');
      }
    }

    final now = DateTime.now().toIso8601String();

    final invoiceData = <String, dynamic>{
      'invoiceNumber': invoice.invoiceNumber.trim(),
      'supplierId': invoice.supplierId,
      'subtotal': subtotal,
      'discount': invoice.discount,
      'total': total,
      'paidAmount': invoice.paidAmount,
      'paymentMethod': invoice.paymentMethod,
      'notes': invoice.notes,
      'invoiceDate': invoice.invoiceDate.toIso8601String(),
      'createdAt': now,

      // اطلاعات پرداخت اولیه، برای ثبت در گردش تأمین‌کننده
      'paymentDueDate': paymentDueDate,
      'chequeNumber': chequeNumber,
      'chequeBank': chequeBank,
    };

    return _db.recordPurchaseInvoice(invoiceData, preparedItems);
  }

  /// دریافت فاکتورهای خرید
  Future<List<Map<String, dynamic>>> getInvoices({
    String search = '',
    int limit = 500,
  }) {
    return _db.getPurchaseInvoices(search: search, limit: limit);
  }

  /// دریافت یک فاکتور با شناسه
  Future<Map<String, dynamic>?> getInvoiceById(int id) {
    return _db.getPurchaseInvoiceById(id);
  }

  /// دریافت اقلام یک فاکتور
  Future<List<Map<String, dynamic>>> getInvoiceItems(int invoiceId) {
    return _db.getPurchaseItems(invoiceId);
  }

  /// مجموع خرید در بازه زمانی
  Future<int> getPurchaseTotal({
    String? fromDate,
    String? toDate,
  }) {
    return _db.getPurchaseTotal(
      fromDate: fromDate,
      toDate: toDate,
    );
  }
}
