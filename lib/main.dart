// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'core/services/notification_service.dart';
import 'core/services/security_service.dart';
import 'core/theme/app_theme.dart';
import 'features/navigation/main_scaffold.dart';
import 'features/onboarding/screens/onboarding_screen.dart';
import 'features/security/screens/pin_lock_screen.dart';
import 'providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Local Notifications
  try {
    await NotificationService.instance.init();
  } catch (_) {}

  // Check Onboarding & Security state
  const storage = FlutterSecureStorage();
  final hasCompletedOnboarding = await storage.read(key: 'has_completed_onboarding') == 'true';
  final hasPin = await SecurityService.hasPin();

  runApp(
    ProviderScope(
      child: HisabBookApp(
        hasCompletedOnboarding: hasCompletedOnboarding,
        hasPin: hasPin,
      ),
    ),
  );
}

class HisabBookApp extends ConsumerStatefulWidget {
  final bool hasCompletedOnboarding;
  final bool hasPin;

  const HisabBookApp({
    super.key,
    required this.hasCompletedOnboarding,
    required this.hasPin,
  });

  @override
  ConsumerState<HisabBookApp> createState() => _HisabBookAppState();
}

class _HisabBookAppState extends ConsumerState<HisabBookApp> {
  late bool _onboardingDone;
  late bool _isUnlocked;

  @override
  void initState() {
    super.initState();
    _onboardingDone = widget.hasCompletedOnboarding;
    _isUnlocked = !widget.hasPin;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    Widget homeWidget;
    if (!_onboardingDone) {
      homeWidget = OnboardingScreen(
        onFinish: () => setState(() => _onboardingDone = true),
      );
    } else if (!_isUnlocked) {
      homeWidget = PinLockScreen(
        isSetup: false,
        onSuccess: () => setState(() => _isUnlocked = true),
      );
    } else {
      homeWidget = const MainScaffold();
    }

    return MaterialApp(
      title: 'HisabBook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      home: homeWidget,
    );
  }
}
