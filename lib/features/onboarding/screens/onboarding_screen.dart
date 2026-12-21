// lib/features/onboarding/screens/onboarding_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/settings_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onFinish;

  const OnboardingScreen({super.key, required this.onFinish});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                children: [
                  // Page 1: Welcome & Offline Guarantee
                  _buildPage(
                    icon: Icons.account_balance_wallet_rounded,
                    title: lang == 'bn' ? 'হিসাববুকে স্বাগতম' : 'Welcome to HisabBook',
                    subtitle: lang == 'bn'
                        ? 'আপনার আয়-ব্যয়, ঋণ ও বাজেটের সম্পূর্ণ নিয়ন্ত্রণ নিন আপনার নিজের হাতে।'
                        : 'Take full control of your income, expenses, debts, and budgets.',
                    extra: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.shield_rounded, color: AppColors.primary, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              lang == 'bn'
                                  ? '১০০% অফলাইন এবং নিরাপদ। আপনার কোনো ডাটা সার্ভারে পাঠানো হয় না।'
                                  : '100% Offline & Private. Your financial records never leave your device.',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Page 2: Language & Currency Selection
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.language_rounded, size: 64, color: AppColors.primary),
                        const SizedBox(height: 24),
                        Text(
                          lang == 'bn' ? 'পছন্দের ভাষা ও মুদ্রা নির্বাচন করুন' : 'Choose Language & Currency',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        // Language Selector
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'bn', label: Text('বাংলা')),
                            ButtonSegment(value: 'en', label: Text('English')),
                          ],
                          selected: {settings.languageCode},
                          onSelectionChanged: (val) {
                            ref.read(settingsProvider.notifier).setLanguage(val.first);
                          },
                        ),
                        const SizedBox(height: 24),
                        // Currency Selector
                        DropdownButtonFormField<String>(
                          value: settings.currencyCode,
                          decoration: InputDecoration(
                            labelText: lang == 'bn' ? 'মূল মুদ্রা' : 'Default Currency',
                            prefixIcon: const Icon(Icons.payments_outlined),
                          ),
                          items: AppConstants.supportedCurrencies.map((c) {
                            return DropdownMenuItem<String>(
                              value: c['code'],
                              child: Text('${c['code']} (${c['symbol']}) - ${c['name']}'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              final match = AppConstants.supportedCurrencies.firstWhere((c) => c['code'] == val);
                              ref.read(settingsProvider.notifier).setCurrency(val, match['symbol'] ?? '৳');
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Bottom controls
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Page Indicators
                  Row(
                    children: List.generate(2, (index) {
                      return Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index ? AppColors.primary : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      if (_currentPage < 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      } else {
                        const storage = FlutterSecureStorage();
                        await storage.write(key: 'has_completed_onboarding', value: 'true');
                        widget.onFinish();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    ),
                    child: Text(
                      _currentPage == 1
                          ? (lang == 'bn' ? 'শুরু করুন' : 'Get Started')
                          : (lang == 'bn' ? 'পরবর্তী' : 'Next'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? extra,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 72, color: AppColors.primary),
          ),
          const SizedBox(height: 32),
          Text(
            title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade600, height: 1.4),
            textAlign: TextAlign.center,
          ),
          if (extra != null) ...[
            const SizedBox(height: 32),
            extra,
          ],
        ],
      ),
    );
  }
}
