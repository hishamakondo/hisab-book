// lib/providers/settings_provider.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants/app_constants.dart';

class SettingsState {
  final ThemeMode themeMode;
  final String currencyCode;
  final String currencySymbol;
  final String languageCode;
  final bool isPrivacyHidden;
  final bool isAppLocked;
  final String displayName;

  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.currencyCode = 'BDT',
    this.currencySymbol = '৳',
    this.languageCode = 'bn',
    this.isPrivacyHidden = false,
    this.isAppLocked = false,
    this.displayName = 'HisabBook User',
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? currencyCode,
    String? currencySymbol,
    String? languageCode,
    bool? isPrivacyHidden,
    bool? isAppLocked,
    String? displayName,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      languageCode: languageCode ?? this.languageCode,
      isPrivacyHidden: isPrivacyHidden ?? this.isPrivacyHidden,
      isAppLocked: isAppLocked ?? this.isAppLocked,
      displayName: displayName ?? this.displayName,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  static const _storage = FlutterSecureStorage();

  SettingsNotifier() : super(const SettingsState()) {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final themeStr = await _storage.read(key: 'pref_theme');
    final currCode = await _storage.read(key: 'pref_currency') ?? 'BDT';
    final lang = await _storage.read(key: 'pref_language') ?? 'bn';
    final privacy = await _storage.read(key: 'pref_privacy') == 'true';
    final name = await _storage.read(key: 'pref_name') ?? 'HisabBook User';

    ThemeMode theme = ThemeMode.system;
    if (themeStr == 'light') theme = ThemeMode.light;
    if (themeStr == 'dark') theme = ThemeMode.dark;

    final currMatch = AppConstants.supportedCurrencies.firstWhere(
      (c) => c['code'] == currCode,
      orElse: () => {'code': 'BDT', 'symbol': '৳'},
    );

    state = state.copyWith(
      themeMode: theme,
      currencyCode: currCode,
      currencySymbol: currMatch['symbol'] ?? '৳',
      languageCode: lang,
      isPrivacyHidden: privacy,
      displayName: name,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final str = mode == ThemeMode.light ? 'light' : (mode == ThemeMode.dark ? 'dark' : 'system');
    await _storage.write(key: 'pref_theme', value: str);
  }

  Future<void> setCurrency(String code, String symbol) async {
    state = state.copyWith(currencyCode: code, currencySymbol: symbol);
    await _storage.write(key: 'pref_currency', value: code);
  }

  Future<void> setLanguage(String lang) async {
    state = state.copyWith(languageCode: lang);
    await _storage.write(key: 'pref_language', value: lang);
  }

  Future<void> togglePrivacy() async {
    final newPriv = !state.isPrivacyHidden;
    state = state.copyWith(isPrivacyHidden: newPriv);
    await _storage.write(key: 'pref_privacy', value: newPriv ? 'true' : 'false');
  }

  void setAppLocked(bool locked) {
    state = state.copyWith(isAppLocked: locked);
  }

  Future<void> setDisplayName(String name) async {
    state = state.copyWith(displayName: name);
    await _storage.write(key: 'pref_name', value: name);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});
