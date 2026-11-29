
class Customer {
  final int? id;
  final String name;
  final String phone;
  final String address;
  final String notes;
  final bool isActive;
  final int balance;
  final String createdAt;
  final String updatedAt;

  Customer({
    this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    this.isActive = true,
    this.balance = 0,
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
      'balance': balance,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as int?,
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      notes: map['notes']?.toString() ?? '',
      isActive: (map['isActive'] ?? 1) == 1,
      balance: (map['balance'] as num?)?.toInt() ?? 0,
      createdAt: map['createdAt']?.toString() ?? '',
      updatedAt: map['updatedAt']?.toString() ?? '',
    );
  }

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    bool? isActive,
    int? balance,
    String? createdAt,
    String? updatedAt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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

  CustomerTransaction({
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
      type: map['type']?.toString() ?? 'debt',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      description: map['description']?.toString() ?? '',
      dueDate: map['dueDate']?.toString(),
      createdAt: map['createdAt']?.toString() ?? '',
    );
  }
}
