
class Customer {
  final int? id;
  final String name;
  final String phone;
  final String address;
  final String notes;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int balance;

  const Customer({
    this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.balance = 0,
  });

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
    int? balance,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      balance: balance ?? this.balance,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone.trim().isEmpty ? null : phone.trim(),
      'address': address,
      'notes': notes,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      isActive: (map['isActive'] as num?)?.toInt() == 1,
      createdAt: map['createdAt'] as String? ?? '',
      updatedAt: map['updatedAt'] as String? ?? '',
      balance: (map['balance'] as num?)?.toInt() ?? 0,
    );
  }
}

class CustomerTransaction {
  final int? id;
  final int customerId;
  final String type;
  final int amount;
  final String description;
  final String? dueDate;
  final String createdAt;

  const CustomerTransaction({
    this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    this.description = '',
    this.dueDate,
    required this.createdAt,
  });

  bool get isDebt => type == 'debt';
  bool get isPayment => type == 'payment';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'type': type,
      'amount': amount,
      'description': description,
      'dueDate': dueDate,
      'createdAt': createdAt,
    };
  }

  factory CustomerTransaction.fromMap(Map<String, dynamic> map) {
    return CustomerTransaction(
      id: map['id'] as int?,
      customerId: (map['customerId'] as num).toInt(),
      type: map['type'] as String? ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      description: map['description'] as String? ?? '',
      dueDate: map['dueDate'] as String?,
      createdAt: map['createdAt'] as String? ?? '',
    );
  }
}
