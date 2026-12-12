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
import '../../listings/presentation/listings_provider.dart';
import '../../listings/presentation/student_discovery_screen.dart';
import '../../matches/domain/match_model.dart';
import '../../matches/presentation/matches_provider.dart';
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

    // Dot badges: a pending review on any owned listing, and any live match.
    final owned = ref.watch(myListingsProvider).valueOrNull ?? const [];
    var pendingInterest = 0;
    for (final listing in owned) {
      pendingInterest +=
          ref.watch(pendingLikesProvider(listing.id)).valueOrNull?.length ?? 0;
    }
    final liveMatches = (ref.watch(matchesProvider).valueOrNull ?? const [])
        .where(
            (match) => match.status == MatchStatus.active && !match.isExpired)
        .length;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: GlassSurface(
            borderRadius: BorderRadius.circular(30),
            child: SizedBox(
              height: 68,
              child: Row(
                children: [
                  _NavItem(
                    index: 0,
                    label: 'Discover',
                    icon: Icons.style_outlined,
                    selectedIndex: selectedIndex,
                    onTap: () => _select(ref, 0),
                  ),
                  _NavItem(
                    index: 1,
                    label: 'My Listings',
                    icon: Icons.apartment_outlined,
                    selectedIndex: selectedIndex,
                    onTap: () => _select(ref, 1),
                    badge: pendingInterest > 0
                        ? _NavBadge(
                            color: AppTheme.passRed,
                            badgeKey: const Key('nav_queue_badge'),
                          )
                        : null,
                  ),
                  _NavItem(
                    index: 2,
                    label: 'Matches',
                    icon: Icons.chat_bubble_outline,
                    selectedIndex: selectedIndex,
                    onTap: () => _select(ref, 2),
                    badge: liveMatches > 0
                        ? _NavBadge(
                            color: AppTheme.sageDeep,
                            badgeKey: const Key('nav_matches_badge'),
                          )
                        : null,
                  ),
                  _NavItem(
                    index: 3,
                    label: 'Profile',
                    icon: Icons.person_outline,
                    selectedIndex: selectedIndex,
                    onTap: () => _select(ref, 3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _select(WidgetRef ref, int index) {
    HapticFeedback.selectionClick();
    ref.read(navigationIndexProvider.notifier).state = index;
  }
}

class _NavItem extends StatelessWidget {
  final int index;
  final String label;
  final IconData icon;
  final int selectedIndex;
  final VoidCallback onTap;
  final Widget? badge;

  const _NavItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.selectedIndex,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final active = index == selectedIndex;
    final color = active ? AppTheme.sageDeep : AppTheme.textSecondary;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: active
                        ? AppTheme.sageLight.withValues(alpha: 0.36)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(icon, size: 21, color: color),
                ),
                if (badge != null) Positioned(top: -2, right: 6, child: badge!),
              ],
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 160),
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
                letterSpacing: -0.1,
                height: 1.1,
              ),
              child: Text(label),
            ),
            const SizedBox(height: 2),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: active ? 1 : 0,
              child: Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.sageDeep,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavBadge extends StatelessWidget {
  final Color color;
  final Key? badgeKey;

  const _NavBadge({required this.color, this.badgeKey});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: badgeKey,
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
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
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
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
