// lib/models/transaction.dart
import 'dart:convert';

class TransactionItem {
  final String id;
  final String type; // 'income', 'expense', 'transfer', 'debt_borrowed', 'debt_lent', 'refund'
  final double amount;
  final String? categoryId;
  final String accountId;
  final String? toAccountId; // For transfer transactions
  final DateTime dateTime;
  final String paymentMethod;
  final String description;
  final String? notes;
  final List<String> tags;
  final String? receiptPath;
  final bool isStarred;
  final DateTime createdAt;

  const TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    this.categoryId,
    required this.accountId,
    this.toAccountId,
    required this.dateTime,
    this.paymentMethod = 'Cash',
    required this.description,
    this.notes,
    this.tags = const [],
    this.receiptPath,
    this.isStarred = false,
    required this.createdAt,
  });

  TransactionItem copyWith({
    String? id,
    String? type,
    double? amount,
    String? categoryId,
    String? accountId,
    String? toAccountId,
    DateTime? dateTime,
    String? paymentMethod,
    String? description,
    String? notes,
    List<String>? tags,
    String? receiptPath,
    bool? isStarred,
    DateTime? createdAt,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      dateTime: dateTime ?? this.dateTime,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      tags: tags ?? this.tags,
      receiptPath: receiptPath ?? this.receiptPath,
      isStarred: isStarred ?? this.isStarred,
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
      'to_account_id': toAccountId,
      'date_time': dateTime.toIso8601String(),
      'payment_method': paymentMethod,
      'description': description,
      'notes': notes,
      'tags': jsonEncode(tags),
      'receipt_path': receiptPath,
      'is_starred': isStarred ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    List<String> parsedTags = [];
    if (map['tags'] != null && map['tags'].toString().isNotEmpty) {
      try {
        final decoded = jsonDecode(map['tags'] as String);
        if (decoded is List) {
          parsedTags = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {
        parsedTags = [];
      }
    }

    return TransactionItem(
      id: map['id'] as String,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as String?,
      accountId: map['account_id'] as String,
      toAccountId: map['to_account_id'] as String?,
      dateTime: DateTime.parse(map['date_time'] as String),
      paymentMethod: (map['payment_method'] as String?) ?? 'Cash',
      description: map['description'] as String,
      notes: map['notes'] as String?,
      tags: parsedTags,
      receiptPath: map['receipt_path'] as String?,
      isStarred: (map['is_starred'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
