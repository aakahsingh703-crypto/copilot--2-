import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/design_system/app_card.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/place_suggestion.dart';
import 'package:copilot/models/search_filters.dart';
import 'package:copilot/models/city_offering_model.dart';
import 'package:copilot/screens/rides/ride_detail_screen.dart';
import 'package:copilot/widgets/location_search_field.dart';
import 'package:copilot/widgets/animations/staggered_list_animation.dart';
import 'package:copilot/widgets/animations/animated_card.dart';
import 'package:flutter/services.dart';

class SearchResultsScreen extends ConsumerStatefulWidget {
  final String? from;
  final String? to;
  final DateTime? date;
  final PlaceSuggestion? fromPlace;
  final PlaceSuggestion? toPlace;
  final int? passengers;

  const SearchResultsScreen({
    super.key,
    this.from,
    this.to,
    this.date,
    this.fromPlace,
    this.toPlace,
    this.passengers = 1,
  });

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();
  PlaceSuggestion? _fromPlace;
  PlaceSuggestion? _toPlace;
  DateTime? _selectedDate;
  int _passengers = 1;
  SearchParams? _currentSearchParams;

  @override
  void initState() {
    super.initState();
    _fromController.text = widget.from ?? '';
    _toController.text = widget.to ?? '';
    _fromPlace = widget.fromPlace;
    _toPlace = widget.toPlace;
    _selectedDate = widget.date ?? DateTime.now();
    _passengers = widget.passengers ?? 1;

    // Initialize search if places are already provided
    if (_fromPlace != null && _toPlace != null && _selectedDate != null) {
      _performSearch();
    }
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  void _onFromSelected(PlaceSuggestion place) {
    setState(() {
      _fromPlace = place;
      _fromController.text = place.fullAddress;
    });
    _checkAndPerformSearch();
  }

  void _onToSelected(PlaceSuggestion place) {
    setState(() {
      _toPlace = place;
      _toController.text = place.fullAddress;
    });
    _checkAndPerformSearch();
  }

  void _checkAndPerformSearch() {
    if (_fromPlace != null && _toPlace != null && _selectedDate != null) {
      _performSearch();
    }
  }

  void _performSearch() {
    if (_fromPlace != null && _toPlace != null && _selectedDate != null) {
      setState(() {
        _currentSearchParams = SearchParams(
          from: _fromPlace!.fullAddress,
          to: _toPlace!.fullAddress,
          date: _selectedDate!,
        );
      });
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rideDate = DateTime(date.year, date.month, date.day);

    if (rideDate == today) {
      return 'Today';
    } else if (rideDate == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    } else {
      return DateFormat('MMM d').format(date);
    }
  }

  String _formatDuration(double distanceKm) {
    // Estimate: average speed 80 km/h
    final hours = (distanceKm / 80).floor();
    final minutes = ((distanceKm / 80 - hours) * 60).round();
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final ridesAsync = _currentSearchParams != null
        ? ref.watch(searchRidesProvider(_currentSearchParams!))
        : ref.watch(allRidesProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          color: AppColors.textPrimary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Search Rides', style: AppTypography.titleLarge),
      ),
      body: Column(
        children: [
          // Search Parameters Section
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            color: AppColors.cardWhite,
            child: Column(
              children: [
                // From Location
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: LocationSearchField(
                          controller: _fromController,
                          hintText: 'Departure location',
                          icon: Icons.location_on,
                          onSelected: _onFromSelected,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: AppSpacing.md,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // To Location
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: LocationSearchField(
                          controller: _toController,
                          hintText: 'Destination location',
                          icon: Icons.location_on,
                          onSelected: _onToSelected,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: AppSpacing.md,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Date and Passengers Row
                Row(
                  children: [
                    Expanded(
                      child: _DateField(
                        value: _selectedDate != null
                            ? _formatDate(_selectedDate!)
                            : 'Today',
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate ?? DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (date != null) {
                            setState(() {
                              _selectedDate = date;
                            });
                            _checkAndPerformSearch();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    _PassengerSelector(
                      count: _passengers,
                      onChanged: (count) {
                        setState(() {
                          _passengers = count;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Divider with Results Count and Filters
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            color: AppColors.cardWhite,
            child: Row(
              children: [
                Expanded(
                  child: ridesAsync.when(
                    data: (rides) => Text(
                      '${rides.length} rides available',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    loading: () => Text(
                      'Loading...',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    error: (_, __) => Text(
                      '0 rides available',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    // Open filters
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Filters',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.borderLight),

          // Rides List
          Expanded(
            child: ridesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primaryGreen),
              ),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Failed to load rides',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              data: (rides) {
                if (rides.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 64,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'No rides found',
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Try adjusting your search criteria',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: rides.length,
                  itemBuilder: (context, index) {
                    final ride = rides[index];
                    return StaggeredListAnimation(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _RideCard(
                          ride: ride,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RideDetailScreen(ride: ride),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationField extends StatelessWidget {
  final String value;
  final Color iconColor;
  final VoidCallback onTap;

  const _LocationField({
    required this.value,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                value,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String value;
  final VoidCallback onTap;

  const _DateField({required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                value,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassengerSelector extends StatelessWidget {
  final int count;
  final ValueChanged<int> onChanged;

  const _PassengerSelector({required this.count, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_rounded, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$count',
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _RideCard extends ConsumerWidget {
  final RideModel ride;
  final VoidCallback onTap;

  const _RideCard({required this.ride, required this.onTap});

  String _formatDuration() {
    if (ride.routeDistanceKm > 0) {
      final hours = (ride.routeDistanceKm / 80).floor();
      final minutes = ((ride.routeDistanceKm / 80 - hours) * 60).round();
      if (hours > 0) {
        return '${hours}h ${minutes}m';
      }
      return '${minutes}m';
    }
    return '5h 30m'; // Default estimate
  }

  List<String> _getAmenities() {
    final amenities = <String>[];
    if (ride.hasAC) amenities.add('AC');
    if (ride.musicPreference == 'music' || ride.ambience == 'music') {
      amenities.add('Music');
    }
    // Add charging if available (you can add this field to RideModel)
    amenities.add('Charging');
    return amenities;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amenities = _getAmenities();
    final currentUserData = ref.watch(currentUserDataProvider);
    final isOwnRide = currentUserData.maybeWhen(
      data: (userData) => userData != null && ride.driverId == userData.id,
      orElse: () => false,
    );

    return AnimatedCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.md,
      backgroundColor: AppColors.cardWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "This is your ride" banner
          if (isOwnRide)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.warning, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.info_outline, color: AppColors.warning, size: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'This is your ride',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          // Driver Info Row
          Row(
            children: [
              // Profile Picture with Verification Badge
              Stack(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.backgroundPastel,
                    backgroundImage: ride.driverPhoto.isNotEmpty
                        ? NetworkImage(ride.driverPhoto)
                        : null,
                    child: ride.driverPhoto.isEmpty
                        ? Text(
                            ride.driverName.isNotEmpty
                                ? ride.driverName[0].toUpperCase()
                                : '?',
                            style: AppTypography.titleMedium.copyWith(
                              color: AppColors.primaryGreen,
                            ),
                          )
                        : null,
                  ),
                  // Verification Badge
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.cardWhite,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 10,
                        color: AppColors.cardWhite,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ride.driverName, style: AppTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(ride.vehicleModel, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              // Rating
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: AppColors.warning, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '${ride.driverRating.toStringAsFixed(1)} (127)', // TODO: Get actual review count
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Route Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(width: 2, height: 24, color: AppColors.borderLight),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Pickup', style: AppTypography.labelSmall),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            ride.departureAddress.isNotEmpty
                                ? ride.departureAddress
                                : ride.departureCity,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Text('Drop-off', style: AppTypography.labelSmall),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            ride.destinationAddress.isNotEmpty
                                ? ride.destinationAddress
                                : ride.destinationCity,
                            style: AppTypography.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    // Show city offerings if available
                    if (ride.cityOfferings.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.xs,
                                ),
                                border: Border.all(
                                  color: AppColors.primaryGreen.withOpacity(
                                    0.3,
                                  ),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.location_city,
                                    size: 12,
                                    color: AppColors.primaryGreen,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Also available from ${ride.cityOfferings.where((c) => c.driverOffersRide).length} cities',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: AppColors.primaryGreen,
                                      fontWeight: FontWeight.w600,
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
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Ride Details Row
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(_formatDuration(), style: AppTypography.bodySmall),
              const SizedBox(width: AppSpacing.md),
              Icon(
                Icons.person_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                '${ride.availableSeats} left',
                style: AppTypography.bodySmall,
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('per seat', style: AppTypography.labelSmall),
                  Text(
                    '₹${ride.pricePerSeat.toStringAsFixed(0)}',
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Amenities Tags
          if (amenities.isNotEmpty)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: amenities.map((amenity) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    amenity,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
