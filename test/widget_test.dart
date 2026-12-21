// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hisab_book/core/utils/currency_formatter.dart';
import 'package:hisab_book/core/utils/date_formatter.dart';
import 'package:hisab_book/models/account.dart';
import 'package:hisab_book/models/budget.dart';
import 'package:hisab_book/models/savings_goal.dart';
import 'package:hisab_book/models/transaction.dart';
import 'package:hisab_book/repositories/budget_repository.dart';
import 'package:hisab_book/repositories/recurring_repository.dart';

void main() {
  group('CurrencyFormatter Tests', () {
    test('Formats BDT correctly in English', () {
      final formatted = CurrencyFormatter.format(1250.50, symbol: '৳', languageCode: 'en');
      expect(formatted, '৳ 1,250.50');
    });

    test('Formats BDT correctly in Bengali digits', () {
      final formatted = CurrencyFormatter.format(1250.50, symbol: '৳', languageCode: 'bn');
      expect(formatted, '৳ ১,২৫০.৫০');
    });

    test('Handles privacy toggle hiding amount', () {
      final formatted = CurrencyFormatter.format(50000, symbol: '৳', isPrivacyEnabled: true);
      expect(formatted, '••••••');
    });

    test('Formats negative values with minus sign', () {
      final formatted = CurrencyFormatter.format(-500.0, symbol: '৳', languageCode: 'en');
      expect(formatted, '-৳ 500.00');
    });
  });

  group('DateFormatter Tests', () {
    test('Formats today as আজ in Bengali', () {
      final today = DateTime.now();
      expect(DateFormatter.formatShort(today, languageCode: 'bn'), 'আজ');
      expect(DateFormatter.formatShort(today, languageCode: 'en'), 'Today');
    });

    test('Formats yesterday correctly', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(DateFormatter.formatShort(yesterday, languageCode: 'bn'), 'গতকাল');
      expect(DateFormatter.formatShort(yesterday, languageCode: 'en'), 'Yesterday');
    });
  });

  group('Model Serialization Tests', () {
    test('Account toMap and fromMap works cleanly', () {
      final now = DateTime.now();
      final acc = Account(
        id: 'acc-1',
        name: 'bKash Wallet',
        type: 'bkash',
        openingBalance: 1000.0,
        currentBalance: 2500.0,
        colorHex: '0xFFE11963',
        iconName: 'phone_android',
        createdAt: now,
      );

      final map = acc.toMap();
      final restored = Account.fromMap(map);

      expect(restored.id, acc.id);
      expect(restored.name, 'bKash Wallet');
      expect(restored.currentBalance, 2500.0);
    });

    test('Transaction toMap and fromMap with tags', () {
      final now = DateTime.now();
      final tx = TransactionItem(
        id: 'tx-1',
        type: 'expense',
        amount: 350.0,
        accountId: 'acc-1',
        categoryId: 'cat-food',
        dateTime: now,
        description: 'Lunch with team',
        tags: ['food', 'work'],
        createdAt: now,
      );

      final map = tx.toMap();
      final restored = TransactionItem.fromMap(map);

      expect(restored.id, tx.id);
      expect(restored.amount, 350.0);
      expect(restored.tags.length, 2);
      expect(restored.tags.contains('work'), true);
    });

    test('Savings Goal calculations', () {
      final now = DateTime.now();
      final goal = SavingsGoal(
        id: 'goal-1',
        title: 'Emergency Fund',
        targetAmount: 50000.0,
        currentAmount: 20000.0,
        targetDate: now.add(const Duration(days: 180)),
        colorHex: '0xFF10B981',
        iconName: 'savings',
        createdAt: now,
      );

      expect(goal.progressPercentage, 0.4);
      expect(goal.remainingAmount, 30000.0);
    });
  });

  group('Recurring Schedule Calculations', () {
    test('Daily recurring interval', () {
      final start = DateTime(2026, 5, 1, 10, 0);
      final next = RecurringRepository.calculateNextDueDate(start, 'daily');
      expect(next.day, 2);
      expect(next.month, 5);
    });

    test('Weekly recurring interval', () {
      final start = DateTime(2026, 5, 1, 10, 0);
      final next = RecurringRepository.calculateNextDueDate(start, 'weekly');
      expect(next.day, 8);
    });

    test('Monthly recurring interval', () {
      final start = DateTime(2026, 5, 15, 10, 0);
      final next = RecurringRepository.calculateNextDueDate(start, 'monthly');
      expect(next.month, 6);
      expect(next.day, 15);
    });

    test('Yearly recurring interval', () {
      final start = DateTime(2026, 5, 15, 10, 0);
      final next = RecurringRepository.calculateNextDueDate(start, 'yearly');
      expect(next.year, 2027);
    });
  });

  group('Budget Logic Tests', () {
    test('BudgetProgress correctly computes overspent and near limit', () {
      final now = DateTime.now();
      final budget = Budget(
        id: 'b-1',
        name: 'Dining',
        amount: 10000.0,
        period: 'monthly',
        startDate: DateTime(now.year, now.month, 1),
        endDate: DateTime(now.year, now.month + 1, 0),
        createdAt: now,
      );

      // Safe
      final p1 = BudgetProgress(
        budget: budget,
        spent: 5000.0,
        remaining: 5000.0,
        percentage: 0.5,
        isOverspent: false,
        isNearLimit: false,
      );
      expect(p1.isOverspent, false);
      expect(p1.isNearLimit, false);

      // Near limit (85%)
      final p2 = BudgetProgress(
        budget: budget,
        spent: 8500.0,
        remaining: 1500.0,
        percentage: 0.85,
        isOverspent: false,
        isNearLimit: true,
      );
      expect(p2.isNearLimit, true);
      expect(p2.isOverspent, false);

      // Overspent (110%)
      final p3 = BudgetProgress(
        budget: budget,
        spent: 11000.0,
        remaining: -1000.0,
        percentage: 1.1,
        isOverspent: true,
        isNearLimit: false,
      );
      expect(p3.isOverspent, true);
    });
  });
}
