// lib/models/recurring_transaction.dart

class RecurringTransaction {
  final String id;
  final String type; // 'income', 'expense'
  final double amount;
  final String? categoryId;
  final String accountId;
  final String interval; // 'daily', 'weekly', 'monthly', 'yearly'
  final DateTime startDate;
  final DateTime nextDueDate;
  final bool isActive;
  final String description;
  final DateTime createdAt;

  const RecurringTransaction({
    required this.id,
    required this.type,
    required this.amount,
    this.categoryId,
    required this.accountId,
    required this.interval,
    required this.startDate,
    required this.nextDueDate,
    this.isActive = true,
    required this.description,
    required this.createdAt,
  });

  RecurringTransaction copyWith({
    String? id,
    String? type,
    double? amount,
    String? categoryId,
    String? accountId,
    String? interval,
    DateTime? startDate,
    DateTime? nextDueDate,
    bool? isActive,
    String? description,
    DateTime? createdAt,
  }) {
    return RecurringTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      interval: interval ?? this.interval,
      startDate: startDate ?? this.startDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      isActive: isActive ?? this.isActive,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'category_id': categoryId,
      'account_id': accountId,
      'interval': interval,
      'start_date': startDate.toIso8601String(),
      'next_due_date': nextDueDate.toIso8601String(),
      'is_active': isActive ? 1 : 0,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory RecurringTransaction.fromMap(Map<String, dynamic> map) {
    return RecurringTransaction(
      id: map['id'] as String,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as String?,
      accountId: map['account_id'] as String,
      interval: map['interval'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      nextDueDate: DateTime.parse(map['next_due_date'] as String),
      isActive: (map['is_active'] as int? ?? 1) == 1,
      description: map['description'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
