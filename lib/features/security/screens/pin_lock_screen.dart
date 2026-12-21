// lib/features/security/screens/pin_lock_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/security_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/settings_provider.dart';

class PinLockScreen extends ConsumerStatefulWidget {
  final bool isSetup;
  final VoidCallback onSuccess;

  const PinLockScreen({
    super.key,
    this.isSetup = false,
    required this.onSuccess,
  });

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> {
  String _enteredPin = '';
  String? _firstPinForConfirm;
  String _errorMessage = '';
  bool _canUseBiometrics = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    if (!widget.isSetup) {
      final isBioEnabled = await SecurityService.isBiometricEnabled();
      if (isBioEnabled) {
        setState(() => _canUseBiometrics = true);
        _triggerBiometricAuth();
      }
    }
  }

  Future<void> _triggerBiometricAuth() async {
    final success = await SecurityService.authenticateBiometric();
    if (success && mounted) {
      ref.read(settingsProvider.notifier).setAppLocked(false);
      widget.onSuccess();
    }
  }

  void _onKeyPress(String val) {
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin += val;
        _errorMessage = '';
      });
      if (_enteredPin.length == 4) {
        _handlePinComplete();
      }
    }
  }

  void _onBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _errorMessage = '';
      });
    }
  }

  Future<void> _handlePinComplete() async {
    if (widget.isSetup) {
      if (_firstPinForConfirm == null) {
        setState(() {
          _firstPinForConfirm = _enteredPin;
          _enteredPin = '';
        });
      } else {
        if (_firstPinForConfirm == _enteredPin) {
          await SecurityService.setPin(_enteredPin);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PIN successfully saved')),
            );
            widget.onSuccess();
          }
        } else {
          setState(() {
            _errorMessage = 'PINs do not match. Try again.';
            _enteredPin = '';
            _firstPinForConfirm = null;
          });
        }
      }
    } else {
      final isValid = await SecurityService.verifyPin(_enteredPin);
      if (isValid) {
        ref.read(settingsProvider.notifier).setAppLocked(false);
        widget.onSuccess();
      } else {
        setState(() {
          _errorMessage = 'Incorrect PIN. Please try again.';
          _enteredPin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    String title;
    if (widget.isSetup) {
      title = _firstPinForConfirm == null
          ? (lang == 'bn' ? '৪ ডিজিটের নতুন পিন সেট করুন' : 'Set a 4-digit PIN')
          : (lang == 'bn' ? 'পিন নিশ্চিত করুন' : 'Confirm your PIN');
    } else {
      title = AppStrings.get('enterPin', lang);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_rounded, size: 48, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              lang == 'bn' ? 'আপনার তথ্য সুরক্ষিত রাখুন' : 'Keep your finances secure',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 28),
            // PIN Dots Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final isFilled = index < _enteredPin.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? AppColors.primary : Colors.transparent,
                    border: Border.all(
                      color: isFilled ? AppColors.primary : Colors.grey.shade400,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            if (_errorMessage.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage,
                style: const TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
            const Spacer(flex: 3),
            // Numeric Keypad
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  _buildKeypadRow(['1', '2', '3']),
                  const SizedBox(height: 16),
                  _buildKeypadRow(['4', '5', '6']),
                  const SizedBox(height: 16),
                  _buildKeypadRow(['7', '8', '9']),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _canUseBiometrics
                          ? IconButton(
                              icon: const Icon(Icons.fingerprint_rounded, size: 32, color: AppColors.primary),
                              onPressed: _triggerBiometricAuth,
                            )
                          : const SizedBox(width: 64),
                      _buildKeyButton('0'),
                      IconButton(
                        icon: const Icon(Icons.backspace_outlined, size: 26),
                        onPressed: _onBackspace,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: keys.map((key) => _buildKeyButton(key)).toList(),
    );
  }

  Widget _buildKeyButton(String text) {
    return InkWell(
      onTap: () => _onKeyPress(text),
      borderRadius: BorderRadius.circular(36),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).cardTheme.color,
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
