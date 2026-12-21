// lib/models/debt.dart

class Debt {
  final String id;
  final String type; // 'borrowed' (I owe), 'lent' (someone owes me)
  final String personName;
  final double amount;
  final double remainingAmount;
  final DateTime date;
  final DateTime? dueDate;
  final String status; // 'unpaid', 'partially_paid', 'paid'
  final String? accountId;
  final String? notes;
  final DateTime createdAt;

  const Debt({
    required this.id,
    required this.type,
    required this.personName,
    required this.amount,
    required this.remainingAmount,
    required this.date,
    this.dueDate,
    required this.status,
    this.accountId,
    this.notes,
    required this.createdAt,
  });

  Debt copyWith({
    String? id,
    String? type,
    String? personName,
    double? amount,
    double? remainingAmount,
    DateTime? date,
    DateTime? dueDate,
    String? status,
    String? accountId,
    String? notes,
    DateTime? createdAt,
  }) {
    return Debt(
      id: id ?? this.id,
      type: type ?? this.type,
      personName: personName ?? this.personName,
      amount: amount ?? this.amount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      date: date ?? this.date,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      accountId: accountId ?? this.accountId,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'person_name': personName,
      'amount': amount,
      'remaining_amount': remainingAmount,
      'date': date.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'status': status,
      'account_id': accountId,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Debt.fromMap(Map<String, dynamic> map) {
    return Debt(
      id: map['id'] as String,
      type: map['type'] as String,
      personName: map['person_name'] as String,
      amount: (map['amount'] as num).toDouble(),
      remainingAmount: (map['remaining_amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      dueDate: map['due_date'] != null
          ? DateTime.parse(map['due_date'] as String)
          : null,
      status: map['status'] as String,
      accountId: map['account_id'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class DebtPayment {
  final String id;
  final String debtId;
  final double amount;
  final DateTime date;
  final String accountId;
  final String? notes;
  final DateTime createdAt;

  const DebtPayment({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.date,
    required this.accountId,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'debt_id': debtId,
      'amount': amount,
      'date': date.toIso8601String(),
      'account_id': accountId,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory DebtPayment.fromMap(Map<String, dynamic> map) {
    return DebtPayment(
      id: map['id'] as String,
      debtId: map['debt_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      accountId: map['account_id'] as String,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
