import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../domain/listing_model.dart';

/// What the visitor chose inside the Discover detail sheet.
enum ListingSheetAction { like, pass }

/// Opens the listing detail sheet used by Discover. Mirrors the prototype's
/// bottom sheet: photo, price, host card, amenities, and Pass / Unlock.
Future<ListingSheetAction?> showListingDetailSheet(
  BuildContext context,
  ListingModel listing,
) {
  return showModalBottomSheet<ListingSheetAction>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    barrierColor: AppTheme.navyDark.withValues(alpha: 0.25),
    builder: (ctx) => _ListingDetailSheet(listing: listing),
  );
}

class _ListingDetailSheet extends StatelessWidget {
  final ListingModel listing;

  const _ListingDetailSheet({required this.listing});

  @override
  Widget build(BuildContext context) {
    final peso = NumberFormat.decimalPattern();
    final height = MediaQuery.sizeOf(context).height * 0.86;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        height: height,
        child: GlassSurface(
          variant: GlassVariant.dense,
          borderRadius: BorderRadius.circular(30),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Column(
              children: [
                SizedBox(
                  height: 224,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (listing.photos.isNotEmpty)
                        Image.network(
                          listing.photos.first,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const _SheetPhotoPlaceholder(),
                        )
                      else
                        const _SheetPhotoPlaceholder(),
                      Positioned(
                        top: 14,
                        right: 14,
                        child: GestureDetector(
                          key: const Key('listing_sheet_close'),
                          onTap: () => Navigator.of(context).pop(),
                          child: GlassSurface(
                            variant: GlassVariant.pill,
                            borderRadius: BorderRadius.circular(999),
                            softShadow: false,
                            child: const SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.close,
                                size: 18,
                                color: AppTheme.navyDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        bottom: 12,
                        child: GlassSurface(
                          variant: GlassVariant.pill,
                          borderRadius: BorderRadius.circular(999),
                          softShadow: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Text(
                            '${listing.propertyType.label} • '
                            '${listing.capacity == 1 ? 'Fits 1 person' : 'Fits ${listing.capacity} people'}',
                            style: const TextStyle(
                              color: AppTheme.navyDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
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
                        Text(
                          listing.title,
                          style: const TextStyle(
                            color: AppTheme.navyDark,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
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
                                  color:
                                      AppTheme.sageLight.withValues(alpha: 0.5),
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
                        const SizedBox(height: 16),
                        const Text(
                          'About this place',
                          style: TextStyle(
                            color: AppTheme.navyDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          listing.description.trim().isEmpty
                              ? 'No description provided.'
                              : listing.description,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            height: 1.55,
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
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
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
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 50,
                                child: TextButton(
                                  key: const Key('listing_pass'),
                                  onPressed: () => Navigator.of(context)
                                      .pop(ListingSheetAction.pass),
                                  style: TextButton.styleFrom(
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.8),
                                    foregroundColor: AppTheme.passRed,
                                    side: BorderSide(
                                      color: AppTheme.passRed
                                          .withValues(alpha: 0.3),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  child: const Text('Pass'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  key: const Key('listing_interest'),
                                  onPressed: () => Navigator.of(context)
                                      .pop(ListingSheetAction.like),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.sageDeep,
                                    minimumSize: const Size.fromHeight(50),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  child:
                                      const Text('Express Interest (Unlock)'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Interest is private. A chat opens only if the owner '
                          'approves.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 10.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetPhotoPlaceholder extends StatelessWidget {
  const _SheetPhotoPlaceholder();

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
        child: Icon(
          Icons.home_work_outlined,
          color: Colors.white,
          size: 42,
        ),
      ),
    );
  }
}
