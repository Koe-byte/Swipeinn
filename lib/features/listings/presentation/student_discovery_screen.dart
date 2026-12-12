import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../auth/presentation/auth_provider.dart';
import '../domain/listing_model.dart';
import 'listing_detail_sheet.dart';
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
  static final NumberFormat _peso = NumberFormat.decimalPattern();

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
              propertyType: _selectedPropertyTypeFilter,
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
      body: AmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              TabHeader(
                kicker: 'You are looking for',
                title: 'Homes',
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                actions: [
                  GlassIconButton(
                    icon: Icons.refresh,
                    tooltip: 'Refresh listings',
                    buttonKey: const Key('discover_refresh'),
                    onPressed: _refresh,
                  ),
                  GlassIconButton(
                    icon: Icons.tune,
                    tooltip: 'Discovery filters',
                    buttonKey: const Key('discover_filters'),
                    showBadge: hiddenCount > 0,
                    onPressed: () => _showFilterSheet(context),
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
    final nextListing = listings.length > 1 ? listings[1] : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: _SwipeListingCard(
        listing: listing,
        nextListing: nextListing,
        onTap: () => _openListing(listing),
        onPass: () => _passListing(listing),
        onLike: () => _likeListing(listing),
      ),
    );
  }

  Future<void> _openListing(ListingModel listing) async {
    final action = await showListingDetailSheet(context, listing);
    if (!mounted || action == null) return;
    if (action == ListingSheetAction.like) {
      await _likeListing(listing);
    } else {
      await _passListing(listing);
    }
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
            return GlassSheetCard(
              maxHeightFactor: 0.84,
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SheetHandle(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Discovery Filters',
                          style: TextStyle(
                            color: AppTheme.navyDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Done',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Max Monthly Budget',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '₱${_peso.format(_maxRentFilter)}',
                        style: const TextStyle(
                          color: AppTheme.sageDeep,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6,
                      activeTrackColor: AppTheme.sageDeep,
                      inactiveTrackColor:
                          AppTheme.sageLight.withValues(alpha: 0.42),
                      thumbColor: AppTheme.sageDeep,
                      overlayColor: AppTheme.sageDeep.withValues(alpha: 0.12),
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 11,
                        elevation: 3,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 20,
                      ),
                      trackShape: const RoundedRectSliderTrackShape(),
                    ),
                    child: Slider(
                      value: _maxRentFilter,
                      min: 2000,
                      max: _maxBudgetFilter,
                      divisions: 48,
                      onChanged: (val) {
                        setSheetState(() => _maxRentFilter = val);
                        setState(() => _maxRentFilter = val);
                      },
                    ),
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₱2,000',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        '₱50,000',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Property Type',
                    style: TextStyle(
                      color: AppTheme.navyDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SelectPill(
                        label: 'All',
                        selected: _selectedPropertyTypeFilter == null,
                        onTap: () {
                          setSheetState(
                              () => _selectedPropertyTypeFilter = null);
                          setState(() => _selectedPropertyTypeFilter = null);
                        },
                      ),
                      ...PropertyType.values.map(
                        (type) => SelectPill(
                          label: type.label,
                          selected: _selectedPropertyTypeFilter == type,
                          onTap: () {
                            final value = _selectedPropertyTypeFilter == type
                                ? null
                                : type;
                            setSheetState(
                                () => _selectedPropertyTypeFilter = value);
                            setState(() => _selectedPropertyTypeFilter = value);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Fits at least',
                    style: TextStyle(
                      color: AppTheme.navyDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var people = 1; people <= 5; people++) ...[
                        if (people > 1) const SizedBox(width: 8),
                        Expanded(
                          child: SelectPill(
                            label: people == 5 ? '5+' : '$people',
                            selected: _minCapacityFilter == people,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            onTap: () {
                              setSheetState(() => _minCapacityFilter = people);
                              setState(() => _minCapacityFilter = people);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.only(top: 14),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Color(0x33CBD5E1),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Show places I passed',
                                style: TextStyle(
                                  color: AppTheme.navyDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ref.read(passedListingIdsProvider).valueOrNull?.length ?? 0} '
                                'passed. Owners never see this.',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GlassToggle(
                          value: _showPassed,
                          onChanged: (value) {
                            _setShowPassed(value);
                            setSheetState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'Apply Filters',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// The draggable deck card with the next card peeking underneath.
class _SwipeListingCard extends StatefulWidget {
  final ListingModel listing;
  final ListingModel? nextListing;
  final VoidCallback onTap;
  final VoidCallback onPass;
  final VoidCallback onLike;

  const _SwipeListingCard({
    required this.listing,
    required this.nextListing,
    required this.onTap,
    required this.onPass,
    required this.onLike,
  });

  @override
  State<_SwipeListingCard> createState() => _SwipeListingCardState();
}

class _SwipeListingCardState extends State<_SwipeListingCard> {
  double _swipeProgress = 0;
  DismissDirection _swipeDirection = DismissDirection.horizontal;

  double get _rotation {
    if (_swipeProgress == 0) return 0;
    final sign = _swipeDirection == DismissDirection.startToEnd ? 1 : -1;
    return sign * _swipeProgress * 0.12;
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.nextListing != null)
          Positioned.fill(
            child: Transform.translate(
              offset: const Offset(0, 8),
              child: Transform.scale(
                scale: 0.95,
                child: Opacity(
                  opacity: 0.65,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _ListingPhoto(
                          photos: widget.nextListing!.photos,
                        ),
                        ColoredBox(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        Transform.rotate(
          angle: _rotation,
          child: Dismissible(
            key: Key(listing.id),
            background: const SizedBox.shrink(),
            secondaryBackground: const SizedBox.shrink(),
            onUpdate: (details) {
              setState(() {
                _swipeDirection = details.direction;
                _swipeProgress = details.progress.clamp(0.0, 1.0).toDouble();
              });
            },
            onDismissed: (direction) {
              setState(() => _swipeProgress = 0);
              if (direction == DismissDirection.endToStart) {
                widget.onPass();
              } else {
                widget.onLike();
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: _DeckCardBody(
                listing: listing,
                swipeProgress: _swipeProgress,
                swipeDirection: _swipeDirection,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeckCardBody extends StatelessWidget {
  final ListingModel listing;
  final double swipeProgress;
  final DismissDirection swipeDirection;

  const _DeckCardBody({
    required this.listing,
    required this.swipeProgress,
    required this.swipeDirection,
  });

  bool get _unlockVisible =>
      swipeDirection == DismissDirection.startToEnd && swipeProgress > 0;

  bool get _passVisible =>
      swipeDirection == DismissDirection.endToStart && swipeProgress > 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyDark.withValues(alpha: 0.16),
            blurRadius: 34,
            spreadRadius: -6,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _ListingPhoto(photos: listing.photos),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x331E293B),
                    Colors.transparent,
                  ],
                  stops: [0, 0.35],
                ),
              ),
            ),
            Positioned(
              top: 64,
              left: 20,
              child: _SwipeBadge(
                label: 'UNLOCK',
                icon: Icons.favorite,
                color: AppTheme.sageDeep,
                opacity: _unlockVisible ? swipeProgress : 0,
              ),
            ),
            Positioned(
              top: 64,
              right: 20,
              child: _SwipeBadge(
                label: 'PASS',
                icon: Icons.close,
                color: AppTheme.passRed,
                opacity: _passVisible ? swipeProgress : 0,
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
                    icon: Icons.home_work_outlined,
                    label: listing.propertyType.label,
                  ),
                  _ListingInfoPill(
                    icon: Icons.people_alt_outlined,
                    label: listing.capacity == 1
                        ? 'Fits 1 person'
                        : 'Fits ${listing.capacity} people',
                  ),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: _InfoPanel(listing: listing),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final ListingModel listing;

  const _InfoPanel({required this.listing});

  @override
  Widget build(BuildContext context) {
    final peso = NumberFormat.decimalPattern();
    return GlassSurface(
      variant: GlassVariant.dense,
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '₱${peso.format(listing.monthlyRent)}',
                        style: const TextStyle(
                          color: AppTheme.navyDark,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.sageLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Tap for details',
                  style: TextStyle(
                    color: AppTheme.sageDeep,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.navyDark,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.3,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.place_outlined,
                  color: AppTheme.sageDeep, size: 14),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  'Pinned near ${listing.latitude.toStringAsFixed(4)}, '
                  '${listing.longitude.toStringAsFixed(4)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(0x59CBD5E1)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome,
                        color: AppTheme.sageDeep, size: 14),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'We think you will love this',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.navyDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if (listing.amenities.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: listing.amenities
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
    );
  }
}

class _ListingPhoto extends StatelessWidget {
  final List<String> photos;

  const _ListingPhoto({required this.photos});

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const _PhotoPlaceholder();
    }
    return Image.network(
      photos.first,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const _PhotoPlaceholder(),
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
        child: Icon(
          Icons.home_work_outlined,
          color: Colors.white,
          size: 42,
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
      variant: GlassVariant.pill,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      softShadow: false,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.sageDeep),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.navyDark,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.2,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.navyDark,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

class _SwipeBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final double opacity;

  const _SwipeBadge({
    required this.label,
    required this.icon,
    required this.color,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity.clamp(0, 1),
      child: Transform.scale(
        scale: 0.92 + (opacity.clamp(0, 1) * 0.08),
        child: GlassSurface(
          variant: GlassVariant.dense,
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          borderColor: color.withValues(alpha: 0.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HiddenListingsBanner extends StatelessWidget {
  final int count;
  final double budget;
  final PropertyType? propertyType;
  final VoidCallback onShowAll;

  const _HiddenListingsBanner({
    required this.count,
    required this.budget,
    required this.propertyType,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    final peso = NumberFormat.decimalPattern();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: GlassSurface(
        key: const Key('discover_hidden_banner'),
        borderRadius: BorderRadius.circular(18),
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        borderColor: AppTheme.sageLight.withValues(alpha: 0.8),
        child: Row(
          children: [
            const Icon(Icons.filter_alt_outlined,
                size: 16, color: AppTheme.sageDeep),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '$count ${count == 1 ? 'listing is' : 'listings are'} '
                          'hidden by your ',
                    ),
                    TextSpan(
                      text: '₱${peso.format(budget)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text: propertyType != null
                          ? ' budget or ${propertyType!.label} filter.'
                          : ' budget or group size.',
                    ),
                  ],
                ),
                style: const TextStyle(
                  color: AppTheme.navyDark,
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ),
            TextButton(
              key: const Key('discover_show_all'),
              onPressed: onShowAll,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.sageDeep,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Show all'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscoverEmptyState extends StatelessWidget {
  const _DiscoverEmptyState();

  @override
  Widget build(BuildContext context) {
    return const _DeckMessage(
      icon: Icons.home_work_outlined,
      title: 'No places to discover yet',
      message: 'Places published here show up in Discover. Add your own from '
          'My Listings.',
    );
  }
}

class _OnlyMyListingsState extends StatelessWidget {
  const _OnlyMyListingsState();

  @override
  Widget build(BuildContext context) {
    return const _DeckMessage(
      icon: Icons.home_work_outlined,
      title: 'No other places yet',
      message: 'Your own listings live in My Listings. Discover shows places '
          'published by other accounts.',
    );
  }
}

class _DiscoverErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _DiscoverErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _DeckMessage(
      icon: Icons.cloud_off,
      title: 'Could not load listings',
      message: 'Check your connection and try again.',
      action: ElevatedButton(
        key: const Key('discover_retry'),
        onPressed: onRetry,
        child: const Text('Try again'),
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
    return _DeckMessage(
      icon: Icons.tune,
      title: 'No listings match your filters',
      message: hiddenCount > 0
          ? '$hiddenCount ${hiddenCount == 1 ? 'place is' : 'places are'} '
              'available if you widen your budget, clear the property type or '
              'lower the group size.'
          : 'There are no available places right now. Check back later.',
      action: hiddenCount > 0
          ? ElevatedButton(
              key: const Key('discover_show_all_empty'),
              onPressed: onShowAll,
              child: const Text('Show all listings'),
            )
          : null,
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
    return _DeckMessage(
      icon: Icons.done_all,
      title: "You've reviewed every listing that matches your filters.",
      message: canShowPassed
          ? 'You passed on some places. You can give them another look.'
          : 'Check back later or widen your filters.',
      action: canShowPassed
          ? ElevatedButton(
              key: const Key('discover_show_passed'),
              onPressed: onShowPassed,
              child: const Text('Show places I passed'),
            )
          : ElevatedButton(
              key: const Key('discover_refresh_empty'),
              onPressed: onRefresh,
              child: const Text('Refresh'),
            ),
    );
  }
}

/// Frosted empty state that matches the prototype's centered deck card.
class _DeckMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _DeckMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: GlassSurface(
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.sageLight.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 24, color: AppTheme.sageDeep),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.navyDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    height: 1.3,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 20),
                  SizedBox(width: double.infinity, child: action!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
