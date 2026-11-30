import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../auth/presentation/auth_landing_screen.dart';
import '../../auth/presentation/auth_provider.dart';
import '../../auth/presentation/preferences_onboarding_screen.dart';
import '../../auth/presentation/verify_email_screen.dart';
import '../../listings/presentation/landlord_studio_screen.dart';
import '../../listings/presentation/student_discovery_screen.dart';
import '../../matches/presentation/matches_screen.dart';
import '../../profile/presentation/profile_screen.dart';

final navigationIndexProvider = StateProvider<int>((ref) => 0);

/// The auth gate. Every account gets the same four tabs: browsing, listing,
/// matches, and profile. There is no renter/owner mode to choose.
class MainNavigationShell extends ConsumerWidget {
  const MainNavigationShell({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authStateProvider);
    final notifier = ref.read(authStateProvider.notifier);

    switch (state.status) {
      case AuthStatus.restoring:
        return const AuthSplashScreen();
      case AuthStatus.failure:
        return _ConnectionErrorScreen(
          message: state.errorMessage ??
              'Could not reach Swipeinn. Check your connection.',
          onRetry: notifier.retry,
        );
      case AuthStatus.signedOut:
        return const AuthLandingScreen();
      case AuthStatus.unverified:
        return const VerifyEmailScreen();
      case AuthStatus.needsOnboarding:
        return const PreferencesOnboardingScreen();
      case AuthStatus.ready:
        return const _AccountShell();
    }
  }
}

class _AccountShell extends ConsumerWidget {
  const _AccountShell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(navigationIndexProvider);

    const pages = [
      StudentDiscoveryScreen(),
      LandlordStudioScreen(),
      MatchesScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: GlassSurface(
            borderRadius: BorderRadius.circular(28),
            fillOpacity: 0.74,
            blurSigma: 24,
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: Colors.transparent,
                indicatorColor: AppTheme.sageLight.withValues(alpha: 0.32),
                elevation: 0,
                height: 70,
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    color:
                        selected ? AppTheme.sageDeep : AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: -0.1,
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  HapticFeedback.selectionClick();
                  ref.read(navigationIndexProvider.notifier).state = index;
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.style_outlined),
                    selectedIcon: _SelectedNavigationIcon(Icons.style),
                    label: 'Discover',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.apartment_outlined),
                    selectedIcon: _SelectedNavigationIcon(Icons.apartment),
                    label: 'My Listings',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.chat_bubble_outline),
                    selectedIcon: _SelectedNavigationIcon(Icons.chat_bubble),
                    label: 'Matches',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: _SelectedNavigationIcon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedNavigationIcon extends StatelessWidget {
  final IconData icon;

  const _SelectedNavigationIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppTheme.sageDeep),
        const SizedBox(height: 2),
        Container(
          width: 4,
          height: 4,
          decoration: const BoxDecoration(
            color: AppTheme.sageDeep,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _ConnectionErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ConnectionErrorScreen({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off,
                  size: 48, color: AppTheme.textSecondary),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
