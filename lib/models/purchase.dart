
class PurchaseInvoice {
  final int? id;
  final String invoiceNumber;
  final int? supplierId;
  final String? supplierName;
  final List<PurchaseItem> items;
  final int subtotal;
  final int discount;
  final int total;
  final int paidAmount;
  final String paymentMethod;
  final String? notes;
  final DateTime invoiceDate;
  final DateTime createdAt;

  const PurchaseInvoice({
    this.id,
    required this.invoiceNumber,
    this.supplierId,
    this.supplierName,
    required this.items,
    required this.subtotal,
    this.discount = 0,
    required this.total,
    this.paidAmount = 0,
    this.paymentMethod = 'cash',
    this.notes,
    required this.invoiceDate,
    required this.createdAt,
  });

  int get remainingAmount => total - paidAmount;

  bool get isPaid => remainingAmount <= 0;

  bool get isPartiallyPaid => paidAmount > 0 && remainingAmount > 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'subtotal': subtotal,
      'discount': discount,
      'total': total,
      'paidAmount': paidAmount,
      'paymentMethod': paymentMethod,
      'notes': notes,
      'invoiceDate': invoiceDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PurchaseInvoice.fromMap(Map<String, dynamic> map) {
    return PurchaseInvoice(
      id: map['id'] as int?,
      invoiceNumber: map['invoiceNumber']?.toString() ?? '',
      supplierId: map['supplierId'] as int?,
      supplierName: map['supplierName']?.toString(),
      items: const [],
      subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
      discount: (map['discount'] as num?)?.toInt() ?? 0,
      total: (map['total'] as num?)?.toInt() ?? 0,
      paidAmount: (map['paidAmount'] as num?)?.toInt() ?? 0,
      paymentMethod: map['paymentMethod']?.toString() ?? 'cash',
      notes: map['notes']?.toString(),
      invoiceDate: DateTime.tryParse(
            map['invoiceDate']?.toString() ?? '',
          ) ??
          DateTime.now(),
      createdAt: DateTime.tryParse(
            map['createdAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}

class PurchaseItem {
  final int? id;
  final int? invoiceId;
  final int? productId;
  final String productName;
  final String unit;
  final double quantity;
  final int unitPurchasePrice;
  final int lineTotal;

  const PurchaseItem({
    this.id,
    this.invoiceId,
    this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitPurchasePrice,
    required this.lineTotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceId': invoiceId,
      'productId': productId,
      'productName': productName,
      'unit': unit,
      'quantity': quantity,
      'unitPurchasePrice': unitPurchasePrice,
      'lineTotal': lineTotal,
    };
  }

  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(
      id: map['id'] as int?,
      invoiceId: map['invoiceId'] as int?,
      productId: map['productId'] as int?,
      productName: map['productName']?.toString() ?? '',
      unit: map['unit']?.toString() ?? 'عدد',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unitPurchasePrice:
          (map['unitPurchasePrice'] as num?)?.toInt() ?? 0,
      lineTotal: (map['lineTotal'] as num?)?.toInt() ?? 0,
    );
  }

  PurchaseItem copyWith({
    int? id,
    int? invoiceId,
    int? productId,
    String? productName,
    String? unit,
    double? quantity,
    int? unitPurchasePrice,
    int? lineTotal,
  }) {
    return PurchaseItem(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      unitPurchasePrice: unitPurchasePrice ?? this.unitPurchasePrice,
      lineTotal: lineTotal ?? this.lineTotal,
    );
  }
}
