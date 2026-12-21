// lib/models/account.dart

class Account {
  final String id;
  final String name;
  final String type; // 'cash', 'bank', 'bkash', 'nagad', 'rocket', 'savings', 'credit_card', 'other'
  final double openingBalance;
  final double currentBalance;
  final String colorHex;
  final String iconName;
  final String? description;
  final bool isDefault;
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalance,
    required this.currentBalance,
    required this.colorHex,
    required this.iconName,
    this.description,
    this.isDefault = false,
    required this.createdAt,
  });

  Account copyWith({
    String? id,
    String? name,
    String? type,
    double? openingBalance,
    double? currentBalance,
    String? colorHex,
    String? iconName,
    String? description,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      openingBalance: openingBalance ?? this.openingBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      colorHex: colorHex ?? this.colorHex,
      iconName: iconName ?? this.iconName,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'opening_balance': openingBalance,
      'current_balance': currentBalance,
      'color_hex': colorHex,
      'icon_name': iconName,
      'description': description,
      'is_default': isDefault ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      openingBalance: (map['opening_balance'] as num).toDouble(),
      currentBalance: (map['current_balance'] as num).toDouble(),
      colorHex: map['color_hex'] as String,
      iconName: map['icon_name'] as String,
      description: map['description'] as String?,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
