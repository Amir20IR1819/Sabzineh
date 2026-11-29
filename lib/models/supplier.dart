
class Supplier {
  final int? id;
  final String name;
  final String phone;
  final String address;
  final String notes;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const Supplier({
    this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'notes': notes,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory Supplier.fromMap(Map<String, dynamic> map) {
    return Supplier(
      id: map['id'] as int?,
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      notes: map['notes']?.toString() ?? '',
      isActive: (map['isActive'] as num?)?.toInt() != 0,
      createdAt: map['createdAt']?.toString() ?? '',
      updatedAt: map['updatedAt']?.toString() ?? '',
    );
  }

  Supplier copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SupplierTransaction {
  final int? id;
  final int supplierId;
  final String type; // purchase, payment
  final int amount;
  final String description;
  final String? dueDate;
  final String? chequeNumber;
  final String? chequeBank;
  final String createdAt;

  const SupplierTransaction({
    this.id,
    required this.supplierId,
    required this.type,
    required this.amount,
    this.description = '',
    this.dueDate,
    this.chequeNumber,
    this.chequeBank,
    required this.createdAt,
  });

  bool get isPurchase => type == 'purchase';
  bool get isPayment => type == 'payment';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'supplierId': supplierId,
      'type': type,
      'amount': amount,
      'description': description,
      'dueDate': dueDate,
      'chequeNumber': chequeNumber,
      'chequeBank': chequeBank,
      'createdAt': createdAt,
    };
  }

  factory SupplierTransaction.fromMap(Map<String, dynamic> map) {
    return SupplierTransaction(
      id: map['id'] as int?,
      supplierId: (map['supplierId'] as num?)?.toInt() ?? 0,
      type: map['type']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      description: map['description']?.toString() ?? '',
      dueDate: map['dueDate']?.toString(),
      chequeNumber: map['chequeNumber']?.toString(),
      chequeBank: map['chequeBank']?.toString(),
      createdAt: map['createdAt']?.toString() ?? '',
    );
  }
}
