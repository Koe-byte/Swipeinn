import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui_kit.dart';
import 'auth_provider.dart';
import 'auth_ui.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

enum _AuthView { landing, signIn, signUp }

/// Signed-out entry point. There is no role to choose: one account can browse
/// places and publish listings.
class AuthLandingScreen extends ConsumerStatefulWidget {
  const AuthLandingScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AuthLandingScreen> createState() => _AuthLandingScreenState();
}

class _AuthLandingScreenState extends ConsumerState<AuthLandingScreen> {
  _AuthView _view = _AuthView.landing;

  /// Address typed on the sign-up screen, used to prefill sign-in after an
  /// "email already registered" response.
  String? _signInEmail;

  /// Clears stale sign-in errors before moving between auth screens.
  void _open(_AuthView view) {
    ref.read(authStateProvider.notifier).clearError();
    setState(() => _view = view);
  }

  @override
  Widget build(BuildContext context) {
    switch (_view) {
      case _AuthView.signIn:
        return SignInScreen(
          initialEmail: _signInEmail,
          onBack: () => _open(_AuthView.landing),
          onCreateAccount: () => _open(_AuthView.signUp),
        );
      case _AuthView.signUp:
        return SignUpScreen(
          onBack: () => _open(_AuthView.landing),
          onSignIn: (email) {
            _signInEmail = email;
            _open(_AuthView.signIn);
          },
        );
      case _AuthView.landing:
        return _buildLanding(context);
    }
  }

  Widget _buildLanding(BuildContext context) {
    final error = ref.watch(authStateProvider).errorMessage;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: AmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.sageLight, AppTheme.sage],
                          ),
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.sageDeep.withValues(alpha: 0.25),
                              blurRadius: 24,
                              spreadRadius: -6,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.home_work_rounded,
                          size: 52,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'SWIPEINN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: AppTheme.navyDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Rentals, matched both ways.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 36),
                    const _LandingFeature(
                      icon: Icons.style_rounded,
                      title: 'Swipe to discover',
                      subtitle:
                          'Browse rooms, bedspaces, and whole units on one map of listings.',
                    ),
                    const SizedBox(height: 16),
                    const _LandingFeature(
                      icon: Icons.handshake_rounded,
                      title: 'Match both ways',
                      subtitle:
                          'A chat opens only after the owner approves your interest.',
                    ),
                    const SizedBox(height: 16),
                    const _LandingFeature(
                      icon: Icons.chat_bubble_rounded,
                      title: 'Chat and book a viewing',
                      subtitle: 'Agree on a schedule without leaving the app.',
                    ),
                    const SizedBox(height: 40),
                    if (error != null) AuthErrorBanner(message: error),
                    PrimaryButton(
                      label: 'Create an account',
                      onPressed: () => _open(_AuthView.signUp),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => _open(_AuthView.signIn),
                      child: const Text('I already have an account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LandingFeature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _LandingFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.sageLight.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppTheme.sageDeep, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppTheme.navyDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown only while the persisted Supabase session is being restored.
class AuthSplashScreen extends StatelessWidget {
  const AuthSplashScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SplashLogo(),
            SizedBox(height: 24),
            CircularProgressIndicator(color: AppTheme.navyDark),
            SizedBox(height: 16),
            Text(
              'Restoring your session...',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.sageLight, AppTheme.sage],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Icon(
        Icons.home_work_rounded,
        size: 46,
        color: Colors.white,
      ),
    );
  }
}
