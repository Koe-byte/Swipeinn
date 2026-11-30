import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../auth/presentation/auth_provider.dart';
import '../domain/listing_model.dart';
import 'listings_provider.dart';

class StudentDiscoveryScreen extends ConsumerStatefulWidget {
  const StudentDiscoveryScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<StudentDiscoveryScreen> createState() =>
      _StudentDiscoveryScreenState();
}

class _StudentDiscoveryScreenState
    extends ConsumerState<StudentDiscoveryScreen> {
  static const double _maxBudgetFilter = 50000.0;

  double _maxRentFilter = _maxBudgetFilter;
  PropertyType? _selectedPropertyTypeFilter;
  int _minCapacityFilter = 1;

  /// Passed cards are hidden by default but can be reviewed again.
  bool _showPassed = false;

  // Past passes are visible during review; fresh dismissals must still advance.
  final Set<String> _passedDuringReview = {};

  void _setShowPassed(bool value) => setState(() {
        _showPassed = value;
        _passedDuringReview.clear();
      });

  /// Cards liked or passed this session. The streams can take a beat to catch
  /// up, and the deck must advance immediately.
  final Set<String> _likedThisSession = {};
  final Set<String> _passedThisSession = {};

  /// Passes undone this session; overrides the persisted pass until the delete
  /// reaches the stream.
  final Set<String> _unpassedThisSession = {};

  @override
  void initState() {
    super.initState();
    final preferences = ref.read(authStateProvider).user?.preferences;
    if (preferences == null) return;

    _maxRentFilter =
        preferences.budgetMax.toDouble().clamp(2000.0, _maxBudgetFilter);
  }

  bool _matchesFilters(ListingModel listing) {
    if (listing.monthlyRent > _maxRentFilter) return false;
    if (listing.capacity < _minCapacityFilter) return false;
    if (_selectedPropertyTypeFilter != null &&
        listing.propertyType != _selectedPropertyTypeFilter) {
      return false;
    }
    return true;
  }

  bool _isHidden(
    String listingId,
    Set<String> likedIds,
    Set<String> passedIds,
  ) {
    if (_likedThisSession.contains(listingId)) return true;
    if (likedIds.contains(listingId)) return true;
    if (_showPassed) return _passedDuringReview.contains(listingId);
    if (_unpassedThisSession.contains(listingId)) return false;
    if (_passedThisSession.contains(listingId)) return true;
    return passedIds.contains(listingId);
  }

  void _refresh() {
    setState(() {
      _likedThisSession.clear();
      _passedThisSession.clear();
      _unpassedThisSession.clear();
    });
    ref.invalidate(discoverListingsProvider);
    ref.invalidate(likedListingIdsProvider);
    ref.invalidate(passedListingIdsProvider);
  }

  void _showAllListings() {
    setState(() {
      _maxRentFilter = _maxBudgetFilter;
      _selectedPropertyTypeFilter = null;
      _minCapacityFilter = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(discoverListingsProvider);
    final likedIds =
        ref.watch(likedListingIdsProvider).valueOrNull ?? const <String>{};
    final passedIds =
        ref.watch(passedListingIdsProvider).valueOrNull ?? const <String>{};
    final currentUid = ref.watch(authStateProvider).user?.uid;
    final allListings = listingsAsync.valueOrNull ?? const <ListingModel>[];

    final otherListings =
        allListings.where((listing) => listing.ownerUid != currentUid).toList();
    final availableListings = otherListings
        .where((listing) =>
            listing.status == ListingStatus.available &&
            !_isHidden(listing.id, likedIds, passedIds))
        .toList();
    final listings = availableListings.where(_matchesFilters).toList();
    final hiddenCount = availableListings.length - listings.length;
    final canShowPassed = passedIds.isNotEmpty && !_showPassed;

    final Widget body;
    if (listingsAsync.isLoading && !listingsAsync.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else if (listingsAsync.hasError && !listingsAsync.hasValue) {
      body = _DiscoverErrorState(onRetry: _refresh);
    } else if (allListings.isEmpty) {
      body = const _DiscoverEmptyState();
    } else if (otherListings.isEmpty && currentUid != null) {
      body = const _OnlyMyListingsState();
    } else {
      body = Column(
        children: [
          if (hiddenCount > 0 && listings.isNotEmpty)
            _HiddenListingsBanner(
              count: hiddenCount,
              budget: _maxRentFilter,
              onShowAll: _showAllListings,
            ),
          Expanded(
            child: _buildDeck(
              listings: listings,
              availableListings: availableListings,
              hiddenCount: hiddenCount,
              canShowPassed: canShowPassed,
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        toolbarHeight: 82,
        titleSpacing: 20,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Discover rentals',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Homes',
              style: TextStyle(
                color: AppTheme.navyDark,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          GlassSurface(
            borderRadius: BorderRadius.circular(20),
            blurSigma: 16,
            fillOpacity: 0.68,
            child: IconButton(
              key: const Key('discover_refresh'),
              tooltip: 'Refresh listings',
              icon: const Icon(Icons.refresh, color: AppTheme.navyDark),
              onPressed: _refresh,
            ),
          ),
          const SizedBox(width: 8),
          GlassSurface(
            borderRadius: BorderRadius.circular(20),
            blurSigma: 16,
            fillOpacity: 0.68,
            child: IconButton(
              key: const Key('discover_filters'),
              tooltip: 'Discovery filters',
              icon: const Icon(Icons.tune, color: AppTheme.navyDark),
              onPressed: () => _showFilterSheet(context),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _DiscoveryBackdrop(child: body),
    );
  }

  Widget _buildDeck({
    required List<ListingModel> listings,
    required List<ListingModel> availableListings,
    required int hiddenCount,
    required bool canShowPassed,
  }) {
    if (listings.isEmpty) {
      if (availableListings.isNotEmpty) {
        return _NoMatchingListingsState(
          hiddenCount: hiddenCount,
          onShowAll: _showAllListings,
        );
      }

      return _ReviewedEveryListingState(
        canShowPassed: canShowPassed,
        onShowPassed: () => _setShowPassed(true),
        onRefresh: _refresh,
      );
    }

    final listing = listings.first;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: _SwipeListingCard(
              listing: listing,
              onTap: () => _openListing(listing),
              onPass: () => _passListing(listing),
              onLike: () => _likeListing(listing),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _GlassActionButton(
                key: const Key('discover_pass'),
                icon: Icons.close,
                iconColor: AppTheme.passRed,
                tooltip: 'Not for me',
                size: 54,
                onPressed: () => _passListing(listing),
              ),
              _GlassActionButton(
                key: const Key('discover_info'),
                icon: Icons.info_outline,
                iconColor: AppTheme.navyDark,
                tooltip: 'Listing details',
                size: 44,
                onPressed: () => _openListing(listing),
              ),
              _GlassActionButton(
                key: const Key('discover_like'),
                icon: Icons.favorite,
                iconColor: AppTheme.sageDeep,
                tooltip: 'Interested',
                size: 58,
                sageHighlight: true,
                onPressed: () => _likeListing(listing),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openListing(ListingModel listing) async {
    final liked = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.listingDetail,
      arguments: ListingDetailArgs(listingId: listing.id),
    );
    if (!mounted || liked != true) return;
    setState(() => _likedThisSession.add(listing.id));
  }

  Future<void> _likeListing(ListingModel listing) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    setState(() => _likedThisSession.add(listing.id));

    try {
      final synced = await ref.read(listingsRepositoryProvider).like(
            listingId: listing.id,
            requesterUid: user.uid,
            requesterName: user.displayName,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Liked "${listing.title}"! Sent to the owner.'
                : 'Liked "${listing.title}" on this device. It will sync once '
                    'the connection is back.',
          ),
          duration: const Duration(seconds: 1),
          backgroundColor: AppTheme.navyDark,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _likedThisSession.remove(listing.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send that like: $error')),
      );
    }
  }

  Future<void> _passListing(ListingModel listing) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    setState(() {
      _passedThisSession.add(listing.id);
      if (_showPassed) _passedDuringReview.add(listing.id);
      _unpassedThisSession.remove(listing.id);
    });

    try {
      final synced = await ref.read(listingsRepositoryProvider).pass(
            listingId: listing.id,
            requesterUid: user.uid,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Passed on "${listing.title}".'
                : 'Passed on "${listing.title}" here. It will sync once the '
                    'connection is back.',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _undoPass(listing),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _passedThisSession.remove(listing.id);
        _passedDuringReview.remove(listing.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save that pass: $error')),
      );
    }
  }

  Future<void> _undoPass(ListingModel listing) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    setState(() {
      _passedThisSession.remove(listing.id);
      _passedDuringReview.remove(listing.id);
      _unpassedThisSession.add(listing.id);
    });

    try {
      final synced = await ref.read(listingsRepositoryProvider).undoPass(
            listingId: listing.id,
            requesterUid: user.uid,
          );
      if (!synced && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The card is back here. The undo will sync once the connection '
              'is back.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _passedThisSession.add(listing.id);
        _unpassedThisSession.remove(listing.id);
        if (_showPassed) _passedDuringReview.add(listing.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not undo that pass: $error')),
      );
    }
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return GlassSurface(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              fillOpacity: 0.94,
              blurSigma: 24,
              padding: const EdgeInsets.all(24.0),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.textSecondary.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Discovery Filters',
                        style: TextStyle(
                          color: AppTheme.navyDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Max Monthly Budget',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '₱${_maxRentFilter.round()}',
                            style: const TextStyle(
                              color: AppTheme.sageDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _maxRentFilter,
                        min: 2000,
                        max: _maxBudgetFilter,
                        divisions: 48,
                        activeColor: AppTheme.sage,
                        inactiveColor:
                            AppTheme.sageLight.withValues(alpha: 0.35),
                        onChanged: (val) {
                          setSheetState(() => _maxRentFilter = val);
                          setState(() => _maxRentFilter = val);
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Property Type',
                        style: TextStyle(
                          color: AppTheme.navyDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _selectedPropertyTypeFilter == null,
                            onSelected: (selected) {
                              setSheetState(
                                  () => _selectedPropertyTypeFilter = null);
                              setState(
                                  () => _selectedPropertyTypeFilter = null);
                            },
                          ),
                          ...PropertyType.values.map(
                            (type) => ChoiceChip(
                              label: Text(type.label),
                              selected: _selectedPropertyTypeFilter == type,
                              onSelected: (selected) {
                                setSheetState(
                                  () => _selectedPropertyTypeFilter =
                                      selected ? type : null,
                                );
                                setState(() => _selectedPropertyTypeFilter =
                                    selected ? type : null);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Fits at least',
                        style: TextStyle(
                          color: AppTheme.navyDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [1, 2, 3, 4, 5].map((people) {
                          return ChoiceChip(
                            label: Text(people == 5 ? '5+' : '$people'),
                            selected: _minCapacityFilter == people,
                            onSelected: (_) {
                              setSheetState(() => _minCapacityFilter = people);
                              setState(() => _minCapacityFilter = people);
                            },
                          );
                        }).toList(),
                      ),
                      const Divider(height: 28),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Show places I passed',
                          style: TextStyle(
                            color: AppTheme.navyDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${ref.read(passedListingIdsProvider).valueOrNull?.length ?? 0} '
                          'passed. Owners never see this.',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        value: _showPassed,
                        activeColor: AppTheme.sage,
                        onChanged: (value) {
                          _setShowPassed(value);
                          setSheetState(() {});
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          backgroundColor: AppTheme.sage,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Apply Filters'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String tooltip;
  final double size;
  final VoidCallback onPressed;
  final bool sageHighlight;

  const _GlassActionButton({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.tooltip,
    required this.size,
    required this.onPressed,
    this.sageHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(size / 2),
        fillOpacity: sageHighlight ? 0.85 : 0.76,
        blurSigma: 18,
        sageAccent: sageHighlight,
        borderColor: sageHighlight
            ? AppTheme.sageLight.withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.9),
        child: InkWell(
          borderRadius: BorderRadius.circular(size / 2),
          onTap: () {
            HapticFeedback.lightImpact();
            onPressed();
          },
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              icon,
              color: sageHighlight ? Colors.white : iconColor,
              size: size * 0.48,
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeListingCard extends StatefulWidget {
  final ListingModel listing;
  final VoidCallback onTap;
  final VoidCallback onPass;
  final VoidCallback onLike;

  const _SwipeListingCard({
    required this.listing,
    required this.onTap,
    required this.onPass,
    required this.onLike,
  });

  @override
  State<_SwipeListingCard> createState() => _SwipeListingCardState();
}

class _SwipeListingCardState extends State<_SwipeListingCard> {
  double _swipeProgress = 0;
  DismissDirection? _swipeDirection;

  @override
  Widget build(BuildContext context) {
    final card = Card(
      clipBehavior: Clip.antiAlias,
      color: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      elevation: 4,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.listing.photos.isNotEmpty)
            Image.network(
              widget.listing.photos.first,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: const Color(0xFFCBD5D1),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            )
          else
            Container(color: const Color(0xFFCBD5D1)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x220F172A),
                  Colors.transparent,
                  Color(0x001E293B),
                  Color(0xE61E293B),
                ],
                stops: [0, 0.28, 0.55, 1],
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ListingInfoPill(
                  icon: Icons.apartment_outlined,
                  label: widget.listing.propertyType.label,
                ),
                _ListingInfoPill(
                  icon: Icons.people_outline,
                  label: 'FITS ${widget.listing.capacity}',
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '₱${widget.listing.monthlyRent.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '/ month',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.listing.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.place_outlined,
                        color: AppTheme.sageLight, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${widget.listing.latitude.toStringAsFixed(4)}, '
                        '${widget.listing.longitude.toStringAsFixed(4)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.84),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GlassSurface(
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  fillOpacity: 0.78,
                  blurSigma: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.auto_awesome,
                              color: AppTheme.sageDeep, size: 15),
                          SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'We think you will love this',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.navyDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (widget.listing.amenities.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: widget.listing.amenities
                              .take(3)
                              .map((amenity) => _AmenityPill(amenity))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Dismissible(
      key: Key(widget.listing.id),
      background: _SwipeStatusBadge(
        label: 'UNLOCK',
        icon: Icons.favorite,
        color: AppTheme.sageDeep,
        alignment: Alignment.centerLeft,
        opacity: _swipeDirection == DismissDirection.startToEnd
            ? _swipeProgress
            : 0,
      ),
      secondaryBackground: _SwipeStatusBadge(
        label: 'PASS',
        icon: Icons.close,
        color: AppTheme.passRed,
        alignment: Alignment.centerRight,
        opacity: _swipeDirection == DismissDirection.endToStart
            ? _swipeProgress
            : 0,
      ),
      onUpdate: (details) {
        setState(() {
          _swipeDirection = details.direction;
          _swipeProgress = details.progress.clamp(0.0, 1.0).toDouble();
        });
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          widget.onPass();
        } else {
          widget.onLike();
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: card,
      ),
    );
  }
}

class _DiscoveryBackdrop extends StatelessWidget {
  final Widget child;

  const _DiscoveryBackdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppTheme.backgroundLight),
          Positioned(
            left: -150,
            top: -130,
            child: _SoftTint(color: const Color(0xFFC6E2DA)),
          ),
          Positioned(
            right: -170,
            top: 100,
            child: _SoftTint(color: const Color(0xFFEBE0D4)),
          ),
          Positioned(
            right: -130,
            bottom: -180,
            child: _SoftTint(color: const Color(0xFFF4D3D6)),
          ),
          child,
        ],
      ),
    );
  }
}

class _SoftTint extends StatelessWidget {
  final Color color;

  const _SoftTint({required this.color});

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 56, sigmaY: 56),
      child: Container(
        width: 340,
        height: 340,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.38), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _ListingInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ListingInfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      blurSigma: 16,
      fillOpacity: 0.72,
      softShadow: false,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.sageDeep),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.navyDark,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmenityPill extends StatelessWidget {
  final String label;

  const _AmenityPill(this.label);

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(14),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      blurSigma: 12,
      fillOpacity: 0.72,
      softShadow: false,
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.navyDark,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _SwipeStatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Alignment alignment;
  final double opacity;

  const _SwipeStatusBadge({
    required this.label,
    required this.icon,
    required this.color,
    required this.alignment,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: AnimatedOpacity(
        opacity: opacity,
        duration: const Duration(milliseconds: 140),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          blurSigma: 16,
          fillOpacity: 0.76,
          borderColor: color.withValues(alpha: 0.48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiscoverEmptyState extends StatelessWidget {
  const _DiscoverEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.home_work_outlined,
                size: 64, color: AppTheme.textSecondary),
            const SizedBox(height: 16),
            const Text(
              'No places to discover yet',
              style: TextStyle(
                color: AppTheme.navyDark,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Places published here show up in Discover. Add your own from My Listings.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnlyMyListingsState extends StatelessWidget {
  const _OnlyMyListingsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.home_work_outlined,
                size: 64, color: AppTheme.textSecondary),
            SizedBox(height: 16),
            Text(
              'No other places yet',
              style: TextStyle(
                color: AppTheme.navyDark,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Your own listings live in My Listings. Discover shows places '
              'published by other accounts.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscoverErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _DiscoverErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off,
                size: 64, color: AppTheme.textSecondary),
            const SizedBox(height: 16),
            const Text(
              'Could not load listings',
              style: TextStyle(
                color: AppTheme.navyDark,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('discover_retry'),
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HiddenListingsBanner extends StatelessWidget {
  final int count;
  final double budget;
  final VoidCallback onShowAll;

  const _HiddenListingsBanner({
    required this.count,
    required this.budget,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('discover_hidden_banner'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppTheme.sageLight.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.sage.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.filter_alt_outlined,
              size: 20, color: AppTheme.sageDeep),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count ${count == 1 ? 'listing is' : 'listings are'} hidden by '
              'your ₱${budget.round()} budget, property type or group size.',
              style: const TextStyle(
                color: AppTheme.navyDark,
                fontSize: 12.5,
                height: 1.3,
              ),
            ),
          ),
          TextButton(
            key: const Key('discover_show_all'),
            onPressed: onShowAll,
            style: TextButton.styleFrom(foregroundColor: AppTheme.sageDeep),
            child: const Text('Show all'),
          ),
        ],
      ),
    );
  }
}

class _NoMatchingListingsState extends StatelessWidget {
  final int hiddenCount;
  final VoidCallback onShowAll;

  const _NoMatchingListingsState({
    required this.hiddenCount,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.tune, size: 64, color: AppTheme.textSecondary),
            const SizedBox(height: 16),
            const Text(
              'No listings match your filters',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.navyDark,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hiddenCount > 0
                  ? '$hiddenCount ${hiddenCount == 1 ? 'place is' : 'places are'} '
                      'available if you widen your budget, clear the property '
                      'type or lower the group size.'
                  : 'There are no available places right now. Check back later.',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppTheme.textSecondary, height: 1.4),
            ),
            if (hiddenCount > 0) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                key: const Key('discover_show_all_empty'),
                onPressed: onShowAll,
                child: const Text('Show all listings'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewedEveryListingState extends StatelessWidget {
  final bool canShowPassed;
  final VoidCallback onShowPassed;
  final VoidCallback onRefresh;

  const _ReviewedEveryListingState({
    required this.canShowPassed,
    required this.onShowPassed,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.done_all, size: 64, color: AppTheme.textSecondary),
            const SizedBox(height: 16),
            const Text(
              "You've reviewed every listing that matches your filters.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.navyDark,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              canShowPassed
                  ? 'You passed on some places. You can give them another look.'
                  : 'Check back later or widen your filters.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            if (canShowPassed)
              ElevatedButton(
                key: const Key('discover_show_passed'),
                onPressed: onShowPassed,
                child: const Text('Show places I passed'),
              )
            else
              ElevatedButton(
                key: const Key('discover_refresh_empty'),
                onPressed: onRefresh,
                child: const Text('Refresh'),
              ),
          ],
        ),
      ),
    );
  }
}
