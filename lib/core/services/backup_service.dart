// lib/core/services/backup_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';

class BackupService {
  static const int schemaVersion = 1;

  // 1. Export JSON Data
  static Future<String> generateBackupData({String? password}) async {
    final db = await DatabaseHelper.instance.database;

    final accounts = await db.query('accounts');
    final categories = await db.query('categories');
    final transactions = await db.query('transactions');
    final budgets = await db.query('budgets');
    final savingsGoals = await db.query('savings_goals');
    final debts = await db.query('debts');
    final debtPayments = await db.query('debt_payments');
    final recurring = await db.query('recurring_transactions');

    final backupMap = {
      'app': 'HisabBook',
      'version': schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'accounts': accounts,
      'categories': categories,
      'transactions': transactions,
      'budgets': budgets,
      'savings_goals': savingsGoals,
      'debts': debts,
      'debt_payments': debtPayments,
      'recurring_transactions': recurring,
    };

    final jsonString = jsonEncode(backupMap);

    if (password != null && password.isNotEmpty) {
      final keyHash = sha256.convert(utf8.encode(password)).bytes;
      final key = enc.Key.fromBase64(base64Encode(keyHash));
      final iv = enc.IV.fromLength(16);
      final encrypter = enc.Encrypter(enc.AES(key));

      final encrypted = encrypter.encrypt(jsonString, iv: iv);
      final encryptedContainer = {
        'encrypted': true,
        'iv': iv.base64,
        'payload': encrypted.base64,
      };
      return jsonEncode(encryptedContainer);
    }

    return jsonString;
  }

  // Save backup file and return file path
  static Future<String> exportBackupToFile({String? password}) async {
    final content = await generateBackupData(password: password);
    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'HisabBook_Backup_${DateTime.now().millisecondsSinceEpoch}.json';
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content);
    return file.path;
  }

  // 2. Restore JSON Data
  static Future<bool> restoreFromData(String dataString, {String? password}) async {
    final Map<String, dynamic> rootMap;
    try {
      rootMap = jsonDecode(dataString) as Map<String, dynamic>;
    } catch (_) {
      return false;
    }

    Map<String, dynamic> backupMap = rootMap;

    if (rootMap['encrypted'] == true) {
      if (password == null || password.isEmpty) {
        throw Exception('Password required for encrypted backup');
      }
      final keyHash = sha256.convert(utf8.encode(password)).bytes;
      final key = enc.Key.fromBase64(base64Encode(keyHash));
      final iv = enc.IV.fromBase64(rootMap['iv'] as String);
      final encrypter = enc.Encrypter(enc.AES(key));
      final decrypted = encrypter.decrypt64(rootMap['payload'] as String, iv: iv);
      backupMap = jsonDecode(decrypted) as Map<String, dynamic>;
    }

    if (backupMap['app'] != 'HisabBook') {
      return false;
    }

    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      await txn.delete('debt_payments');
      await txn.delete('debts');
      await txn.delete('recurring_transactions');
      await txn.delete('savings_goals');
      await txn.delete('budgets');
      await txn.delete('transactions');
      await txn.delete('accounts');
      await txn.delete('categories');

      final accounts = (backupMap['accounts'] as List?) ?? [];
      for (final a in accounts) {
        await txn.insert('accounts', Map<String, dynamic>.from(a as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final categories = (backupMap['categories'] as List?) ?? [];
      for (final c in categories) {
        await txn.insert('categories', Map<String, dynamic>.from(c as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final transactions = (backupMap['transactions'] as List?) ?? [];
      for (final t in transactions) {
        await txn.insert('transactions', Map<String, dynamic>.from(t as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final budgets = (backupMap['budgets'] as List?) ?? [];
      for (final b in budgets) {
        await txn.insert('budgets', Map<String, dynamic>.from(b as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final savingsGoals = (backupMap['savings_goals'] as List?) ?? [];
      for (final s in savingsGoals) {
        await txn.insert('savings_goals', Map<String, dynamic>.from(s as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final debts = (backupMap['debts'] as List?) ?? [];
      for (final d in debts) {
        await txn.insert('debts', Map<String, dynamic>.from(d as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final debtPayments = (backupMap['debt_payments'] as List?) ?? [];
      for (final dp in debtPayments) {
        await txn.insert('debt_payments', Map<String, dynamic>.from(dp as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final recurring = (backupMap['recurring_transactions'] as List?) ?? [];
      for (final r in recurring) {
        await txn.insert('recurring_transactions', Map<String, dynamic>.from(r as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });

    return true;
  }

  // 3. CSV Export for Transactions
  static Future<String> exportTransactionsToCsv() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('''
      SELECT t.id, t.date_time, t.type, c.name as category_name, 
             a.name as account_name, t.amount, t.payment_method, 
             t.description, t.notes, t.tags
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      LEFT JOIN accounts a ON t.account_id = a.id
      ORDER BY t.date_time DESC
    ''');

    final List<List<dynamic>> rows = [
      ['ID', 'Date Time', 'Type', 'Category', 'Account', 'Amount', 'Payment Method', 'Description', 'Notes', 'Tags']
    ];

    for (final row in result) {
      rows.add([
        row['id'],
        row['date_time'],
        row['type'],
        row['category_name'] ?? 'N/A',
        row['account_name'] ?? 'N/A',
        row['amount'],
        row['payment_method'],
        row['description'],
        row['notes'] ?? '',
        row['tags'] ?? '',
      ]);
    }

    final buffer = StringBuffer();
    for (final row in rows) {
      final line = row.map((cell) {
        final str = cell?.toString() ?? '';
        if (str.contains(',') || str.contains('"') || str.contains('\n')) {
          return '"${str.replaceAll('"', '""')}"';
        }
        return str;
      }).join(',');
      buffer.writeln(line);
    }
    final csvContent = buffer.toString();

    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'HisabBook_Transactions_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(csvContent);
    return file.path;
  }

  // 4. PDF Statement Generation
  static Future<String> generatePdfReport({
    required String periodTitle,
    required double totalIncome,
    required double totalExpense,
    required double netSavings,
    required List<Map<String, dynamic>> categoryStats,
    required String currencySymbol,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('HisabBook Financial Report',
                        style: pw.TextStyle(
                            fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#2563EB'))),
                    pw.Text(periodTitle,
                        style: pw.TextStyle(fontSize: 14, color: PdfColor.fromHex('#64748B'))),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    _buildPdfSummaryItem('Total Income', '$currencySymbol ${totalIncome.toStringAsFixed(2)}', '#10B981'),
                    _buildPdfSummaryItem('Total Expense', '$currencySymbol ${totalExpense.toStringAsFixed(2)}', '#EF4444'),
                    _buildPdfSummaryItem('Net Savings', '$currencySymbol ${netSavings.toStringAsFixed(2)}', '#2563EB'),
                  ],
                ),
              ),
              pw.SizedBox(height: 24),
              pw.Text('Expense Breakdown by Category',
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.TableHelper.fromTextArray(
                headers: ['Category', 'Amount', '% of Total Expense'],
                data: categoryStats.map((item) {
                  final catName = item['name'] as String;
                  final amt = (item['amount'] as num).toDouble();
                  final pct = totalExpense > 0 ? (amt / totalExpense * 100).toStringAsFixed(1) : '0.0';
                  return [catName, '$currencySymbol ${amt.toStringAsFixed(2)}', '$pct%'];
                }).toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#2563EB')),
                cellHeight: 28,
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerRight,
                  2: pw.Alignment.centerRight,
                },
              ),
              pw.Spacer(),
              pw.Divider(color: PdfColor.fromHex('#E2E8F0')),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Generated by HisabBook (Offline & Private)',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                  pw.Text(DateTime.now().toString().split('.')[0],
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                ],
              ),
            ],
          );
        },
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'HisabBook_Report_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    return file.path;
  }

  static pw.Widget _buildPdfSummaryItem(String label, String value, String colorHex) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
        pw.SizedBox(height: 4),
        pw.Text(value,
            style: pw.TextStyle(
                fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex(colorHex))),
      ],
    );
  }

  // 5. Share File Helper
  static Future<void> shareFile(String filePath, String subject) async {
    // ignore: deprecated_member_use
    await Share.shareXFiles([XFile(filePath)], subject: subject);
  }
}
