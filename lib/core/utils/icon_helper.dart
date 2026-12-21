// lib/core/utils/icon_helper.dart
import 'package:flutter/material.dart';

class IconHelper {
  static const Map<String, IconData> iconMap = {
    // Expense
    'restaurant': Icons.restaurant,
    'directions_car': Icons.directions_car,
    'shopping_bag': Icons.shopping_bag,
    'home': Icons.home,
    'school': Icons.school,
    'local_hospital': Icons.local_hospital,
    'movie': Icons.movie,
    'receipt_long': Icons.receipt_long,
    'family_restroom': Icons.family_restroom,
    'flight': Icons.flight,
    'spa': Icons.spa,
    'more_horiz': Icons.more_horiz,

    // Income
    'work': Icons.work,
    'store': Icons.store,
    'laptop': Icons.laptop,
    'trending_up': Icons.trending_up,
    'card_giftcard': Icons.card_giftcard,
    'attach_money': Icons.attach_money,

    // Accounts
    'account_balance_wallet': Icons.account_balance_wallet,
    'account_balance': Icons.account_balance,
    'phone_android': Icons.phone_android,
    'phone_iphone': Icons.phone_iphone,
    'credit_card': Icons.credit_card,
    'savings': Icons.savings,
  };

  static IconData getIcon(String? iconName) {
    if (iconName == null) return Icons.category;
    return iconMap[iconName] ?? Icons.category;
  }

  static Color parseColor(String? hexString, {Color fallback = const Color(0xFF2563EB)}) {
    if (hexString == null || hexString.isEmpty) return fallback;
    try {
      final clean = hexString.replaceAll('#', '').replaceAll('0x', '').replaceAll('0X', '');
      if (clean.length == 6) {
        return Color(int.parse('FF$clean', radix: 16));
      } else if (clean.length == 8) {
        return Color(int.parse(clean, radix: 16));
      }
    } catch (_) {}
    return fallback;
  }
}
