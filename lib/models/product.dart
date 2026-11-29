
class Product {
  final int? id;
  final String name;
  final String barcode;
  final String category;
  final String unit;
  final int price;
  final int packPrice;
  final int packCount;
  final int purchasePrice;
  final double stock;
  final double minStock;
  final bool isWeighted;
  final bool isActive;
  final String? imagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    this.id,
    required this.name,
    this.barcode = '',
    this.category = 'عمومی',
    this.unit = 'عدد',
    this.price = 0,
    this.packPrice = 0,
    this.packCount = 1,
    this.purchasePrice = 0,
    this.stock = 0,
    this.minStock = 0,
    this.isWeighted = false,
    this.isActive = true,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isLowStock => minStock > 0 && stock <= minStock;

  int get profitPerUnit => price - purchasePrice;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode.isEmpty ? null : barcode,
      'category': category,
      'unit': unit,
      'price': price,
      'packPrice': packPrice,
      'packCount': packCount,
      'purchasePrice': purchasePrice,
      'stock': stock,
      'minStock': minStock,
      'isWeighted': isWeighted ? 1 : 0,
      'isActive': isActive ? 1 : 0,
      'imagePath': imagePath,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      barcode: map['barcode'] as String? ?? '',
      category: map['category'] as String? ?? 'عمومی',
      unit: map['unit'] as String? ?? 'عدد',
      price: (map['price'] as num?)?.toInt() ?? 0,
      packPrice: (map['packPrice'] as num?)?.toInt() ?? 0,
      packCount: (map['packCount'] as num?)?.toInt() ?? 1,
      purchasePrice: (map['purchasePrice'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toDouble() ?? 0,
      minStock: (map['minStock'] as num?)?.toDouble() ?? 0,
      isWeighted: (map['isWeighted'] as num?)?.toInt() == 1,
      isActive: (map['isActive'] as num?)?.toInt() != 0,
      imagePath: map['imagePath'] as String?,
      createdAt: DateTime.tryParse(
        map['createdAt'] as String? ?? '',
      ) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(
        map['updatedAt'] as String? ?? '',
      ) ?? DateTime.now(),
    );
  }

  Product copyWith({
    int? id,
    String? name,
    String? barcode,
    String? category,
    String? unit,
    int? price,
    int? packPrice,
    int? packCount,
    int? purchasePrice,
    double? stock,
    double? minStock,
    bool? isWeighted,
    bool? isActive,
    String? imagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      packPrice: packPrice ?? this.packPrice,
      packCount: packCount ?? this.packCount,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      isWeighted: isWeighted ?? this.isWeighted,
      isActive: isActive ?? this.isActive,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
