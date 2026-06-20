import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/directions_service.dart';
import 'package:copilot/models/city_offering_model.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/screens/rides/post_ride_screen.dart';

class CitySelectionScreen extends ConsumerStatefulWidget {
  final RouteOption routeOption;
  final List<CityOffering> cities;
  final String fromAddress;
  final String toAddress;
  final double fromLat;
  final double fromLng;
  final double toLat;
  final double toLng;
  final List<({double lat, double lng})>? waypoints;

  const CitySelectionScreen({
    super.key,
    required this.routeOption,
    required this.cities,
    required this.fromAddress,
    required this.toAddress,
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
    this.waypoints,
  });

  @override
  ConsumerState<CitySelectionScreen> createState() =>
      _CitySelectionScreenState();
}

class _CitySelectionScreenState extends ConsumerState<CitySelectionScreen> {
  late List<CityOffering> _cities;

  @override
  void initState() {
    super.initState();
    // Start and end cities are always offered (driver can't unselect them)
    _cities = widget.cities.map((city) {
      // First and last cities should always be offered
      final isFirst = city.order == 0;
      final isLast = city.order == widget.cities.length - 1;
      return city.copyWith(driverOffersRide: isFirst || isLast);
    }).toList();
  }

  void _toggleCity(int index) {
    // Don't allow toggling first and last cities
    if (index == 0 || index == _cities.length - 1) {
      return;
    }

    setState(() {
      _cities[index] = _cities[index].copyWith(
        driverOffersRide: !_cities[index].driverOffersRide,
      );
    });
  }

  void _selectAll() {
    setState(() {
      _cities = _cities.map((city) {
        return city.copyWith(driverOffersRide: true);
      }).toList();
    });
  }

  void _deselectAll() {
    setState(() {
      _cities = _cities.map((city) {
        // Keep first and last selected
        final isFirst = city.order == 0;
        final isLast = city.order == _cities.length - 1;
        return city.copyWith(driverOffersRide: isFirst || isLast);
      }).toList();
    });
  }

  void _proceedToPostRide() {
    // Filter cities where driver offers rides
    final selectedCities = _cities
        .where((city) => city.driverOffersRide)
        .toList();

    // Navigate back to post ride screen with route and city data
    Navigator.of(context).popUntil((route) => route.isFirst);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => PostRideScreen.withRouteData(
          selectedRoute: widget.routeOption,
          cityOfferings: selectedCities,
          fromLat: widget.fromLat,
          fromLng: widget.fromLng,
          toLat: widget.toLat,
          toLng: widget.toLng,
          fromAddress: widget.fromAddress,
          toAddress: widget.toAddress,
          waypoints: widget.waypoints,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedCount = _cities.where((c) => c.driverOffersRide).length;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Select Cities',
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _selectAll,
            child: Text(
              'Select All',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.primaryGreen,
              ),
            ),
          ),
          TextButton(
            onPressed: _deselectAll,
            child: Text(
              'Deselect',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Info Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            color: AppColors.primaryGreen.withOpacity(0.1),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Select cities where you want to offer rides to increase your earnings. Passengers can book from/to these cities.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Cities List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: _cities.length,
              itemBuilder: (context, index) {
                final city = _cities[index];
                final isFirst = index == 0;
                final isLast = index == _cities.length - 1;
                final isSelected = city.driverOffersRide;

                return Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primaryGreen
                          : AppColors.borderLight,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: isFirst || isLast ? null : () => _toggleCity(index),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          // City order indicator
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isFirst
                                  ? AppColors.primaryGreen
                                  : isLast
                                  ? AppColors.error
                                  : AppColors.backgroundPastel,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: AppTypography.labelMedium.copyWith(
                                  color: isFirst || isLast
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          // City info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  city.cityName,
                                  style: AppTypography.labelLarge.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  city.address,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (city.distanceFromStart > 0) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '${city.distanceFromStart.toStringAsFixed(1)} km from start',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Toggle switch
                          if (!isFirst && !isLast)
                            Switch(
                              value: isSelected,
                              onChanged: (_) => _toggleCity(index),
                              activeColor: AppColors.primaryGreen,
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isFirst ? 'Start' : 'End',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.primaryGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Summary and Continue Button
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              boxShadow: AppShadows.cardShadow,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Selected cities:',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '$selectedCount of ${_cities.length}',
                      style: AppTypography.labelLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _proceedToPostRide,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: AppColors.cardWhite,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: Text(
                      'Continue to Post Ride',
                      style: AppTypography.labelLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.cardWhite,
                      ),
                    ),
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
