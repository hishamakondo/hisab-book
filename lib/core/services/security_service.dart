// lib/core/services/security_service.dart
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class SecurityService {
  static const _storage = FlutterSecureStorage();
  static final _localAuth = LocalAuthentication();

  static const _pinKey = 'user_pin_hash';
  static const _biometricKey = 'biometric_enabled';
  static const _salt = 'HisabBook_Secure_Salt_2026';

  static String _hashPin(String pin) {
    final bytes = utf8.encode(pin + _salt);
    return sha256.convert(bytes).toString();
  }

  static Future<bool> hasPin() async {
    final pinHash = await _storage.read(key: _pinKey);
    return pinHash != null && pinHash.isNotEmpty;
  }

  static Future<void> setPin(String pin) async {
    final hash = _hashPin(pin);
    await _storage.write(key: _pinKey, value: hash);
  }

  static Future<bool> verifyPin(String enteredPin) async {
    final storedHash = await _storage.read(key: _pinKey);
    if (storedHash == null) return false;
    return storedHash == _hashPin(enteredPin);
  }

  static Future<void> removePin() async {
    await _storage.delete(key: _pinKey);
    await setBiometricEnabled(false);
  }

  static Future<bool> isBiometricEnabled() async {
    final val = await _storage.read(key: _biometricKey);
    return val == 'true';
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricKey, value: enabled ? 'true' : 'false');
  }

  static Future<bool> canCheckBiometrics() async {
    try {
      final canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final canAuthenticate = canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();
      return canAuthenticate;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticateBiometric() async {
    try {
      final canAuth = await canCheckBiometrics();
      if (!canAuth) return false;

      return await _localAuth.authenticate(
        localizedReason: 'Please authenticate to open HisabBook',
      );
    } catch (_) {
      return false;
    }
  }
}
