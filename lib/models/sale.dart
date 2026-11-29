
class SaleItem {
  final int? id;
  final int? productId;
  final String productName;
  final String unit;
  final double quantity;
  final int unitPrice;
  final int discount;
  final bool isWeighted;

  const SaleItem({
    this.id,
    this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    this.discount = 0,
    this.isWeighted = false,
  });

  int get grossTotal => (quantity * unitPrice).round();

  int get total {
    final result = grossTotal - discount;
    return result < 0 ? 0 : result;
  }

  SaleItem copyWith({
    int? id,
    int? productId,
    String? productName,
    String? unit,
    double? quantity,
    int? unitPrice,
    int? discount,
    bool? isWeighted,
  }) {
    return SaleItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      discount: discount ?? this.discount,
      isWeighted: isWeighted ?? this.isWeighted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'unit': unit,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'discount': discount,
      'isWeighted': isWeighted ? 1 : 0,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'] as int?,
      productId: map['productId'] as int?,
      productName: map['productName'] as String? ?? '',
      unit: map['unit'] as String? ?? 'عدد',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unitPrice: (map['unitPrice'] as num?)?.toInt() ?? 0,
      discount: (map['discount'] as num?)?.toInt() ?? 0,
      isWeighted: (map['isWeighted'] as num?)?.toInt() == 1,
    );
  }
}

class Sale {
  final int? id;
  final String invoiceNumber;
  final String? customerName;
  final int subtotal;
  final int discount;
  final int total;
  final int paid;
  final String paymentMethod;
  final String createdAt;
  final List<SaleItem> items;

  const Sale({
    this.id,
    required this.invoiceNumber,
    this.customerName,
    required this.subtotal,
    this.discount = 0,
    required this.total,
    required this.paid,
    this.paymentMethod = 'cash',
    required this.createdAt,
    this.items = const [],
  });

  int get remaining => total - paid;

  bool get isPaid => remaining <= 0;

  bool get hasDebt => remaining > 0;

  Sale copyWith({
    int? id,
    String? invoiceNumber,
    String? customerName,
    int? subtotal,
    int? discount,
    int? total,
    int? paid,
    String? paymentMethod,
    String? createdAt,
    List<SaleItem>? items,
  }) {
    return Sale(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customerName: customerName ?? this.customerName,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      total: total ?? this.total,
      paid: paid ?? this.paid,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'customerName': customerName,
      'subtotal': subtotal,
      'discount': discount,
      'total': total,
      'paid': paid,
      'paymentMethod': paymentMethod,
      'createdAt': createdAt,
    };
  }

  factory Sale.fromMap(
    Map<String, dynamic> map, {
    List<SaleItem> items = const [],
  }) {
    return Sale(
      id: map['id'] as int?,
      invoiceNumber: map['invoiceNumber'] as String? ?? '',
      customerName: map['customerName'] as String?,
      subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
      discount: (map['discount'] as num?)?.toInt() ?? 0,
      total: (map['total'] as num?)?.toInt() ?? 0,
      paid: (map['paid'] as num?)?.toInt() ?? 0,
      paymentMethod: map['paymentMethod'] as String? ?? 'cash',
      createdAt: map['createdAt'] as String? ?? '',
      items: items,
    );
  }
}
