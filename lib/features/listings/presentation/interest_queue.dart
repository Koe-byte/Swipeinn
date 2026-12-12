import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../matches/domain/match_model.dart';
import '../domain/listing_model.dart';
import 'listings_provider.dart';

/// Approving opens a chat, which is the only way a conversation can start.
Future<void> approveInterest(
  BuildContext context,
  WidgetRef ref,
  ListingModel listing,
  ListingLike like,
) async {
  final now = DateTime.now();
  final match = MatchModel(
    id: '${listing.id}_${like.requesterUid}',
    listingId: listing.id,
    listingTitle: listing.title,
    ownerUid: listing.ownerUid,
    requesterUid: like.requesterUid,
    participantUids: [listing.ownerUid, like.requesterUid],
    status: MatchStatus.active,
    matchedAt: now,
    expiresAt: now.add(const Duration(hours: 24)),
  );

  try {
    // One database function creates the match and closes the like in the same
    // transaction. Without it a failure between the two writes could leave an
    // approved renter with no chat, or a chat still in the queue.
    final approved = await ref
        .read(listingsRepositoryProvider)
        .approveInterest(match: match);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          approved
              ? 'Approved ${like.displayName}! Match opened in Matches.'
              : 'Approval saved on this device. It will sync once the '
                  'connection is back.',
        ),
        backgroundColor: AppTheme.navyDark,
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not approve this request: $error')),
    );
  }
}

Future<void> rejectInterest(
  BuildContext context,
  WidgetRef ref,
  ListingModel listing,
  ListingLike like,
) async {
  try {
    final rejected = await ref.read(listingsRepositoryProvider).rejectInterest(
          listingId: listing.id,
          requesterUid: like.requesterUid,
        );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          rejected
              ? 'Passed on ${like.displayName}. They will not be notified.'
              : 'Rejection saved on this device. It will sync once the '
                  'connection is back.',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              final reopened =
                  await ref.read(listingsRepositoryProvider).reopenInterest(
                        listingId: listing.id,
                        requesterUid: like.requesterUid,
                      );
              if (!reopened) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'The request is back here. The undo will sync once the '
                      'connection is back.',
                    ),
                  ),
                );
              }
            } catch (error) {
              messenger.showSnackBar(
                SnackBar(content: Text('Could not undo that: $error')),
              );
            }
          },
        ),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not pass on this request: $error')),
    );
  }
}

String relativeUnlock(DateTime likedAt) {
  final diff = DateTime.now().difference(likedAt);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

/// The publisher's review queue for one listing, rendered inline exactly like
/// the prototype's HOST STUDIO cards.
class InterestQueueList extends ConsumerWidget {
  final ListingModel listing;

  const InterestQueueList({Key? key, required this.listing}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likesAsync = ref.watch(pendingLikesProvider(listing.id));

    return likesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: LinearProgressIndicator(minHeight: 2),
      ),
      error: (error, _) => Text(
        'Could not load interest: $error',
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
      ),
      data: (likes) {
        if (likes.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white),
            ),
            child: const Text(
              'No interest yet — new renter unlocks appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          );
        }

        return Column(
          children: [
            for (var i = 0; i < likes.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _InterestTile(listing: listing, like: likes[i]),
            ],
          ],
        );
      },
    );
  }
}

class _InterestTile extends ConsumerWidget {
  final ListingModel listing;
  final ListingLike like;

  const _InterestTile({required this.listing, required this.like});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initial =
        like.displayName.isNotEmpty ? like.displayName[0].toUpperCase() : 'R';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.sageLight.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppTheme.sageDeep,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      like.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Unlocked ${relativeUnlock(like.likedAt)}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            '"Wants to view this place"',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: TextButton(
                    key: Key('reject_interest_${like.requesterUid}'),
                    onPressed: () =>
                        rejectInterest(context, ref, listing, like),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.passRed,
                      side: BorderSide(
                        color: AppTheme.passRed.withValues(alpha: 0.3),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 34,
                  child: ElevatedButton(
                    key: Key('approve_interest_${like.requesterUid}'),
                    onPressed: () =>
                        approveInterest(context, ref, listing, like),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.sageDeep,
                      minimumSize: const Size.fromHeight(34),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('Approve'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
