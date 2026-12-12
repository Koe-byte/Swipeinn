import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../auth/presentation/auth_provider.dart';
import '../domain/listing_model.dart';
import 'listings_provider.dart';

/// Full listing view. Owners get edit/delete/review actions; everyone else can
/// express interest, which is the same pending like the swipe deck creates.
class ListingDetailScreen extends ConsumerStatefulWidget {
  final String listingId;

  const ListingDetailScreen({Key? key, required this.listingId})
      : super(key: key);

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  bool _sendingInterest = false;

  Future<void> _sendInterest(ListingModel listing) async {
    final user = ref.read(authStateProvider).user;
    if (user == null || _sendingInterest) return;

    setState(() => _sendingInterest = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final synced = await ref.read(listingsRepositoryProvider).like(
            listingId: listing.id,
            requesterUid: user.uid,
            requesterName: user.displayName,
          );
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Unlocked "${listing.title}"! Interest sent to the owner.'
                : 'Unlocked "${listing.title}" on this device. It will sync '
                    'once the connection is back.',
          ),
          duration: const Duration(seconds: 1),
          backgroundColor: AppTheme.navyDark,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _sendingInterest = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Could not send that like: $error')),
      );
    }
  }

  Future<void> _deleteListing(ListingModel listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text(
          '"${listing.title}" will be removed from Discover and My Listings. '
          'Existing chats and viewing history are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            key: const Key('listing_delete_confirm'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.passRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final deleted =
        await ref.read(listingsRepositoryProvider).deleteListing(listing.id);
    if (!mounted) return;

    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? '"${listing.title}" was deleted. Existing chats were kept.'
              : '"${listing.title}" was removed here. Other devices may still '
                  'show it until they reconnect.',
        ),
      ),
    );
  }

  void _openEditor(ListingModel listing) {
    Navigator.of(context).pushNamed(
      AppRoutes.listingEditor,
      arguments: ListingEditorArgs(listing: listing),
    );
  }

  void _openReviewQueue(ListingModel listing) {
    Navigator.of(context).pushNamed(
      AppRoutes.listingReviewQueue,
      arguments: ListingReviewQueueArgs(listing: listing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listingAsync = ref.watch(listingProvider(widget.listingId));
    final currentUid = ref.watch(authStateProvider).user?.uid;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Listing details'),
        backgroundColor: Colors.transparent,
      ),
      body: AmbientBackdrop(
        child: listingAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => EmptyStateView(
            icon: Icons.cloud_off,
            title: 'Could not load this listing',
            message: '$error',
            action: ElevatedButton(
              onPressed: () =>
                  ref.invalidate(listingProvider(widget.listingId)),
              child: const Text('Try again'),
            ),
          ),
          data: (listing) {
            if (listing == null) {
              return EmptyStateView(
                icon: Icons.home_work_outlined,
                title: 'Listing unavailable',
                message: 'It may have been removed by its owner or is no '
                    'longer shared.',
                action: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Go back'),
                ),
              );
            }

            final isOwner = listing.isOwnedBy(currentUid);
            return _ListingBody(
              listing: listing,
              isOwner: isOwner,
              isSendingInterest: _sendingInterest,
              onSendInterest: () => _sendInterest(listing),
              onEdit: () => _openEditor(listing),
              onReviewQueue: () => _openReviewQueue(listing),
              onDelete: () => _deleteListing(listing),
            );
          },
        ),
      ),
    );
  }
}

class _ListingBody extends StatelessWidget {
  final ListingModel listing;
  final bool isOwner;
  final bool isSendingInterest;
  final VoidCallback onSendInterest;
  final VoidCallback onEdit;
  final VoidCallback onReviewQueue;
  final VoidCallback onDelete;

  const _ListingBody({
    required this.listing,
    required this.isOwner,
    required this.isSendingInterest,
    required this.onSendInterest,
    required this.onEdit,
    required this.onReviewQueue,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final peso = NumberFormat.decimalPattern();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: _PhotoGallery(photos: listing.photos),
              ),
              const SizedBox(height: 14),
              GlassSurface(
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '₱${peso.format(listing.monthlyRent)}',
                            style: const TextStyle(
                              color: AppTheme.navyDark,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const TextSpan(
                            text: ' / month',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listing.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navyDark,
                              height: 1.3,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SoftBadge(
                          label: listing.propertyType.label,
                          color: AppTheme.sageDeep,
                          background:
                              AppTheme.sageLight.withValues(alpha: 0.35),
                        ),
                        const SizedBox(width: 6),
                        SoftBadge(
                          label: listing.capacity == 1
                              ? 'Fits 1'
                              : 'Fits ${listing.capacity}',
                          color: AppTheme.navyDark,
                          background: Colors.white.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppTheme.sageDeep,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '${listing.propertyType.label} • '
                            '${listing.capacity == 1 ? 'Fits 1 person' : 'Fits ${listing.capacity} people'} • '
                            '${listing.latitude.toStringAsFixed(4)}, '
                            '${listing.longitude.toStringAsFixed(4)}',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlassSurface(
                      borderRadius: BorderRadius.circular(16),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppTheme.sageLight.withValues(alpha: 0.5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.home_work_outlined,
                              size: 18,
                              color: AppTheme.sageDeep,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Swipeinn host',
                                  style: TextStyle(
                                    color: AppTheme.navyDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 1),
                                Text(
                                  '✓ Verified host',
                                  style: TextStyle(
                                    color: AppTheme.verifiedBlue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Text(
                            'Replies ~15m',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassSurface(
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'About this place',
                      style: TextStyle(
                        color: AppTheme.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      listing.description.trim().isEmpty
                          ? 'No description provided.'
                          : listing.description,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Included Amenities',
                      style: TextStyle(
                        color: AppTheme.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (listing.amenities.isEmpty)
                      const Text(
                        'No amenities listed.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: listing.amenities
                            .map(
                              (amenity) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white),
                                ),
                                child: Text(
                                  amenity,
                                  style: const TextStyle(
                                    color: AppTheme.navyDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    if (isOwner) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.sageLight.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.sageLight.withValues(alpha: 0.7),
                          ),
                        ),
                        child: const Text(
                          'This is your listing. Interest from other accounts '
                          'shows up in the Review Queue.',
                          style: TextStyle(
                            color: AppTheme.navyDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        _ActionBar(
          isOwner: isOwner,
          isSendingInterest: isSendingInterest,
          onSendInterest: onSendInterest,
          onEdit: onEdit,
          onReviewQueue: onReviewQueue,
          onDelete: onDelete,
        ),
      ],
    );
  }
}

/// Pinned primary actions floating over the backdrop like the prototype's
/// bottom glass bars.
class _ActionBar extends StatelessWidget {
  final bool isOwner;
  final bool isSendingInterest;
  final VoidCallback onSendInterest;
  final VoidCallback onEdit;
  final VoidCallback onReviewQueue;
  final VoidCallback onDelete;

  const _ActionBar({
    required this.isOwner,
    required this.isSendingInterest,
    required this.onSendInterest,
    required this.onEdit,
    required this.onReviewQueue,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: GlassSurface(
          variant: GlassVariant.dense,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(10),
          child: isOwner
              ? Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          key: const Key('listing_review'),
                          onPressed: onReviewQueue,
                          icon: const Icon(Icons.people_alt_outlined, size: 18),
                          label: const Text('Review Queue'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RoundAction(
                      actionKey: const Key('listing_edit'),
                      tooltip: 'Edit listing',
                      icon: Icons.edit_outlined,
                      onPressed: onEdit,
                    ),
                    const SizedBox(width: 8),
                    _RoundAction(
                      actionKey: const Key('listing_delete'),
                      tooltip: 'Delete listing',
                      icon: Icons.delete_outline,
                      color: AppTheme.passRed,
                      onPressed: onDelete,
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        key: const Key('listing_interest'),
                        onPressed: isSendingInterest ? null : onSendInterest,
                        icon: isSendingInterest
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.favorite, size: 18),
                        label: Text(
                          isSendingInterest
                              ? 'Sending interest...'
                              : 'Express Interest (Unlock)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Interest is private. A chat opens only if the owner '
                      'approves.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final Key actionKey;
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _RoundAction({
    required this.actionKey,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color = AppTheme.navyDark,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassSurface(
        variant: GlassVariant.pill,
        borderRadius: BorderRadius.circular(16),
        softShadow: false,
        child: InkWell(
          key: actionKey,
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

/// Swipeable photo strip at the top of the detail screen.
///
/// A listing with no photos keeps the old placeholder. A single photo renders
/// as a plain cover image, so the extra affordances only appear when there is
/// actually something to swipe to.
class _PhotoGallery extends StatefulWidget {
  final List<String> photos;

  const _PhotoGallery({required this.photos});

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    if (photos.isEmpty) {
      return const SizedBox(height: 224, child: _PhotoPlaceholder());
    }
    if (photos.length == 1) {
      return SizedBox(
        height: 224,
        width: double.infinity,
        child: Image.network(
          photos.first,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const _PhotoPlaceholder(),
        ),
      );
    }

    return SizedBox(
      height: 224,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: photos.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) => Image.network(
              photos[index],
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const _PhotoPlaceholder(),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: GlassSurface(
              variant: GlassVariant.pill,
              borderRadius: BorderRadius.circular(999),
              softShadow: false,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              child: Text(
                '${_index + 1}/${photos.length}',
                style: const TextStyle(
                  color: AppTheme.navyDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < photos.length; index++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: index == _index ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: index == _index
                          ? AppTheme.sageDeep
                          : Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD9E7E2), Color(0xFFEBE0D4)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.home_work_outlined, size: 42, color: Colors.white),
            SizedBox(height: 8),
            Text(
              'No photo added',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
