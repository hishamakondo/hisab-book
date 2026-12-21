// lib/core/utils/date_formatter.dart
import 'package:intl/intl.dart';
import 'currency_formatter.dart';

class DateFormatter {
  static String formatShort(DateTime date, {String languageCode = 'bn'}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDate = DateTime(date.year, date.month, date.day);

    if (itemDate == today) {
      return languageCode == 'bn' ? 'আজ' : 'Today';
    } else if (itemDate == today.subtract(const Duration(days: 1))) {
      return languageCode == 'bn' ? 'গতকাল' : 'Yesterday';
    }

    final formatted = DateFormat('dd MMM, yyyy').format(date);
    if (languageCode == 'bn') {
      return CurrencyFormatter.toBengaliNumber(formatted);
    }
    return formatted;
  }

  static String formatFull(DateTime date, {String languageCode = 'bn'}) {
    final formatted = DateFormat('dd MMMM yyyy, hh:mm a').format(date);
    if (languageCode == 'bn') {
      return CurrencyFormatter.toBengaliNumber(formatted);
    }
    return formatted;
  }

  static String formatMonthYear(DateTime date, {String languageCode = 'bn'}) {
    final formatted = DateFormat('MMMM yyyy').format(date);
    if (languageCode == 'bn') {
      return CurrencyFormatter.toBengaliNumber(formatted);
    }
    return formatted;
  }
}
