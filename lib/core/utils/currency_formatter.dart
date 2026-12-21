// lib/core/utils/currency_formatter.dart
import 'package:intl/intl.dart';

class CurrencyFormatter {
  static const Map<String, String> _bnDigits = {
    '0': '০',
    '1': '১',
    '2': '২',
    '3': '৩',
    '4': '৪',
    '5': '৫',
    '6': '৬',
    '7': '৭',
    '8': '৮',
    '9': '৯',
    '.': '.',
    ',': ',',
    '-': '-',
  };

  static String format(
    double amount, {
    String symbol = '৳',
    bool isPrivacyEnabled = false,
    String languageCode = 'bn',
    bool showSign = false,
  }) {
    if (isPrivacyEnabled) {
      return '••••••';
    }

    final isNegative = amount < 0;
    final absAmount = amount.abs();
    
    // Format with commas and 2 decimals
    final formatter = NumberFormat("#,##0.00", "en_US");
    String formattedNumber = formatter.format(absAmount);

    if (languageCode == 'bn') {
      final buffer = StringBuffer();
      for (int i = 0; i < formattedNumber.length; i++) {
        final char = formattedNumber[i];
        buffer.write(_bnDigits[char] ?? char);
      }
      formattedNumber = buffer.toString();
    }

    final sign = isNegative ? '-' : (showSign ? '+' : '');
    return '$sign$symbol $formattedNumber';
  }

  static String toBengaliNumber(String input) {
    final buffer = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final char = input[i];
      buffer.write(_bnDigits[char] ?? char);
    }
    return buffer.toString();
  }
}
