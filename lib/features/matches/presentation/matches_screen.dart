import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../auth/presentation/auth_provider.dart';
import '../domain/match_model.dart';
import 'chat_screen.dart';
import 'matches_provider.dart';

class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(matchesProvider);
    final currentUid = ref.watch(authStateProvider).user?.uid;

    final Widget body;
    if (matchesAsync.isLoading && !matchesAsync.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else if (matchesAsync.hasError && !matchesAsync.hasValue) {
      body = GlassMessageCard(
        icon: Icons.cloud_off,
        title: 'Could not load your matches',
        message: '${matchesAsync.error}',
      );
    } else {
      final matches = matchesAsync.valueOrNull ?? const <MatchModel>[];
      final activeMatches = matches
          .where((m) => m.status == MatchStatus.active && !m.isExpired)
          .toList();
      final closedMatches = matches
          .where((m) => m.isExpired || m.status != MatchStatus.active)
          .toList();

      if (matches.isEmpty) {
        body = const _MatchesEmptyState();
      } else {
        body = ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          children: [
            for (var i = 0; i < activeMatches.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _MatchCard(
                match: activeMatches[i],
                currentUid: currentUid,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        match: activeMatches[i],
                        listingTitle: activeMatches[i].displayTitle,
                      ),
                    ),
                  );
                },
              ),
            ],
            if (closedMatches.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'CLOSED',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              ...closedMatches.map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassSurface(
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.timer_off_outlined,
                            size: 18, color: AppTheme.textSecondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            m.displayTitle,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Text(
                          'Closed',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: AmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const TabHeader(
                kicker: '24h Connections',
                title: 'Matches',
                titleSize: 26,
                padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final MatchModel match;
  final String? currentUid;
  final VoidCallback onTap;

  const _MatchCard({
    required this.match,
    required this.currentUid,
    required this.onTap,
  });

  String get _preview {
    if (match.messagesCount == 0) return 'Waiting for the first message';
    if (match.lastMessage.trim().isEmpty) return 'Chat opened';
    return match.lastMessage;
  }

  String get _remainingLabel {
    final remaining = match.remainingTime;
    if (remaining == Duration.zero) return 'Chat open';
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;
    return '${hours}h ${minutes}m left';
  }

  @override
  Widget build(BuildContext context) {
    final isRequester = currentUid == match.requesterUid;
    final role = isRequester ? 'Owner' : 'Renter';
    final initial = match.displayTitle.isNotEmpty
        ? match.displayTitle[0].toUpperCase()
        : 'M';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.sageLight.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: const TextStyle(
                  color: AppTheme.sageDeep,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          match.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.navyDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.sageLight.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _remainingLabel,
                          style: const TextStyle(
                            color: AppTheme.sageDeep,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$role • ${isRequester ? 'Direct with owner' : 'Direct with renter'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.navyDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    match.viewingStatus == ViewingStatus.proposed
                        ? '📅 Viewing proposal pending'
                        : _preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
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
}

class _MatchesEmptyState extends StatelessWidget {
  const _MatchesEmptyState();

  @override
  Widget build(BuildContext context) {
    return const GlassMessageCard(
      icon: Icons.favorite_border,
      title: 'No matches yet',
      message: 'When you like a place and the owner approves, your chat opens '
          'here.',
    );
  }
}
