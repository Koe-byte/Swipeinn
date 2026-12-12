import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../domain/listing_model.dart';
import 'interest_queue.dart';
import 'listings_provider.dart';

/// The signed-in account's published places. Any account can own listings.
class LandlordStudioScreen extends ConsumerWidget {
  const LandlordStudioScreen({Key? key}) : super(key: key);

  void _openEditor(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.listingEditor,
      arguments: const ListingEditorArgs(),
    );
  }

  void _openListing(BuildContext context, ListingModel listing) {
    Navigator.of(context).pushNamed(
      AppRoutes.listingDetail,
      arguments: ListingDetailArgs(listingId: listing.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(myListingsProvider);

    final Widget body;
    if (listingsAsync.isLoading && !listingsAsync.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else if (listingsAsync.hasError && !listingsAsync.hasValue) {
      body = GlassMessageCard(
        icon: Icons.cloud_off,
        title: 'Could not load your listings',
        message: '${listingsAsync.error}\nPull to retry from Discover.',
      );
    } else {
      final listings = listingsAsync.valueOrNull ?? const <ListingModel>[];
      body = listings.isEmpty
          ? _EmptyListings(onPublish: () => _openEditor(context))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              itemCount: listings.length,
              itemBuilder: (context, index) {
                final listing = listings[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _OwnedListingCard(
                    listing: listing,
                    onTap: () => _openListing(context, listing),
                  ),
                );
              },
            );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: AmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              TabHeader(
                kicker: 'Host Studio',
                title: 'My Listings',
                titleSize: 26,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                actions: [
                  GestureDetector(
                    key: const Key('open_listing_editor'),
                    onTap: () => _openEditor(context),
                    child: GlassSurface(
                      variant: GlassVariant.sage,
                      borderRadius: BorderRadius.circular(18),
                      softShadow: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '+',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Publish',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnedListingCard extends ConsumerWidget {
  final ListingModel listing;
  final VoidCallback onTap;

  const _OwnedListingCard({required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peso = NumberFormat.decimalPattern();
    final pending =
        ref.watch(pendingLikesProvider(listing.id)).valueOrNull?.length ?? 0;

    return GlassSurface(
      borderRadius: BorderRadius.circular(26),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: listing.photos.isEmpty
                        ? const _CardPhotoPlaceholder()
                        : Image.network(
                            listing.photos.first,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const _CardPhotoPlaceholder(),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          SoftBadge(
                            label: listing.propertyType.label,
                            color: AppTheme.sageDeep,
                            background:
                                AppTheme.sageLight.withValues(alpha: 0.4),
                          ),
                          SoftBadge(
                            label: 'FITS ${listing.capacity}',
                            color: AppTheme.navyDark,
                            background: Colors.white.withValues(alpha: 0.8),
                          ),
                          if (listing.status != ListingStatus.available)
                            SoftBadge(
                              label: listing.status.name.toUpperCase(),
                              color: AppTheme.passRed,
                              background:
                                  AppTheme.passRed.withValues(alpha: 0.12),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        listing.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.navyDark,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '₱${peso.format(listing.monthlyRent)}',
                              style: const TextStyle(
                                color: AppTheme.sageDeep,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const TextSpan(
                              text: '  / mo',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0x33CBD5E1))),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Review Queue',
                        style: TextStyle(
                          color: AppTheme.navyDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: pending > 0
                            ? AppTheme.passRed.withValues(alpha: 0.15)
                            : Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pending pending',
                        style: TextStyle(
                          color: pending > 0
                              ? AppTheme.passRed
                              : AppTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InterestQueueList(listing: listing),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardPhotoPlaceholder extends StatelessWidget {
  const _CardPhotoPlaceholder();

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
        child: Icon(Icons.home_work_outlined, color: Colors.white, size: 26),
      ),
    );
  }
}

class _EmptyListings extends StatelessWidget {
  final VoidCallback onPublish;

  const _EmptyListings({required this.onPublish});

  @override
  Widget build(BuildContext context) {
    return GlassMessageCard(
      icon: Icons.apartment_outlined,
      title: 'No listings published yet.',
      message: 'Publish a place and it appears in Discover for every other '
          'account.',
      action: PrimaryButton(
        label: 'Publish a place',
        onPressed: onPublish,
      ),
    );
  }
}
