import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../domain/listing_model.dart';
import 'interest_queue.dart';
import 'listings_provider.dart';

/// Who expressed interest in one of your listings. Approving a renter opens a
/// chat, which is the only way a conversation can start.
class LandlordReviewQueueScreen extends ConsumerWidget {
  final ListingModel listing;

  const LandlordReviewQueueScreen({Key? key, required this.listing})
      : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likesAsync = ref.watch(pendingLikesProvider(listing.id));

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'REVIEW QUEUE',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            Text(
              listing.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.navyDark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      body: AmbientBackdrop(
        child: likesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text(
              'Could not load interest: $error',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          data: (likes) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              GlassSurface(
                borderRadius: BorderRadius.circular(26),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Who unlocked this place',
                            style: TextStyle(
                              color: AppTheme.navyDark,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: likes.isEmpty
                                ? Colors.white.withValues(alpha: 0.7)
                                : AppTheme.passRed.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${likes.length} pending',
                            style: TextStyle(
                              color: likes.isEmpty
                                  ? AppTheme.textSecondary
                                  : AppTheme.passRed,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InterestQueueList(listing: listing),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
