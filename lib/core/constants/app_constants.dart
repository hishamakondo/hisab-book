// lib/core/constants/app_constants.dart

class AppConstants {
  static const String appName = 'HisabBook';
  static const String appTagline = 'Take Control of Your Money.';
  static const String appVersion = '1.0.0';

  // Currency constants
  static const List<Map<String, String>> supportedCurrencies = [
    {'code': 'BDT', 'symbol': '৳', 'name': 'Bangladeshi Taka'},
    {'code': 'USD', 'symbol': '\$', 'name': 'US Dollar'},
    {'code': 'EUR', 'symbol': '€', 'name': 'Euro'},
    {'code': 'GBP', 'symbol': '£', 'name': 'British Pound'},
    {'code': 'INR', 'symbol': '₹', 'name': 'Indian Rupee'},
  ];

  static const List<String> paymentMethods = [
    'Cash',
    'Bank Transfer',
    'bKash',
    'Nagad',
    'Rocket',
    'Debit Card',
    'Credit Card',
    'Cheque',
    'Other'
  ];

  // Default Categories
  static const List<Map<String, dynamic>> defaultExpenseCategories = [
    {'name': 'Food', 'icon': 'restaurant', 'color': '0xFFEF4444'},
    {'name': 'Transportation', 'icon': 'directions_car', 'color': '0xFFF97316'},
    {'name': 'Shopping', 'icon': 'shopping_bag', 'color': '0xFFEC4899'},
    {'name': 'Housing', 'icon': 'home', 'color': '0xFF8B5CF6'},
    {'name': 'Education', 'icon': 'school', 'color': '0xFF3B82F6'},
    {'name': 'Healthcare', 'icon': 'local_hospital', 'color': '0xFF10B981'},
    {'name': 'Entertainment', 'icon': 'movie', 'color': '0xFFF59E0B'},
    {'name': 'Bills', 'icon': 'receipt_long', 'color': '0xFF64748B'},
    {'name': 'Family', 'icon': 'family_restroom', 'color': '0xFF14B8A6'},
    {'name': 'Travel', 'icon': 'flight', 'color': '0xFF06B6D4'},
    {'name': 'Personal Care', 'icon': 'spa', 'color': '0xFFA855F7'},
    {'name': 'Others', 'icon': 'more_horiz', 'color': '0xFF94A3B8'},
  ];

  static const List<Map<String, dynamic>> defaultIncomeCategories = [
    {'name': 'Salary', 'icon': 'work', 'color': '0xFF10B981'},
    {'name': 'Business', 'icon': 'store', 'color': '0xFF059669'},
    {'name': 'Freelancing', 'icon': 'laptop', 'color': '0xFF3B82F6'},
    {'name': 'Investment Returns', 'icon': 'trending_up', 'color': '0xFF8B5CF6'},
    {'name': 'Gifts', 'icon': 'card_giftcard', 'color': '0xFFEC4899'},
    {'name': 'Other Income', 'icon': 'attach_money', 'color': '0xFF14B8A6'},
  ];

  // Default initial accounts
  static const List<Map<String, dynamic>> defaultAccounts = [
    {
      'name': 'Cash',
      'type': 'cash',
      'opening_balance': 0.0,
      'color_hex': '0xFF10B981',
      'icon_name': 'account_balance_wallet',
      'description': 'Physical cash wallet',
      'is_default': 1,
    },
    {
      'name': 'Bank Account',
      'type': 'bank',
      'opening_balance': 0.0,
      'color_hex': '0xFF2563EB',
      'icon_name': 'account_balance',
      'description': 'Primary bank account',
      'is_default': 0,
    },
    {
      'name': 'bKash',
      'type': 'bkash',
      'opening_balance': 0.0,
      'color_hex': '0xFFE11963',
      'icon_name': 'phone_android',
      'description': 'bKash personal wallet',
      'is_default': 0,
    },
    {
      'name': 'Nagad',
      'type': 'nagad',
      'opening_balance': 0.0,
      'color_hex': '0xFFF58220',
      'icon_name': 'phone_iphone',
      'description': 'Nagad wallet',
      'is_default': 0,
    },
  ];
}
