import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:copilot/theme/app_theme.dart';
import 'package:copilot/widgets/design_system/app_card.dart';
import 'package:copilot/widgets/design_system/app_search_bar.dart';
import 'package:copilot/widgets/design_system/app_ride_card.dart';

/// Nearby rides screen with map overlay matching the design reference
class NearbyRidesScreen extends StatelessWidget {
  const NearbyRidesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: Stack(
        children: [
          // Map View (Top Half)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.5,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(AppRadius.xl),
                bottomRight: Radius.circular(AppRadius.xl),
              ),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(40.6, -74.0), // Example coordinates
                  initialZoom: 13,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    subdomains: const ['a', 'b', 'c'],
                    userAgentPackageName: 'com.easyride.app',
                  ),
                  // Add markers for rides here
                ],
              ),
            ),
          ),

          // Search Bar Overlay
          Positioned(
            top: MediaQuery.of(context).padding.top + AppSpacing.md,
            left: AppSpacing.md,
            right: AppSpacing.md,
            child: AppSearchBar(hintText: 'Where are you going?'),
          ),

          // Rides List (Bottom Half)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.5,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.xl),
                  topRight: Radius.circular(AppRadius.xl),
                ),
                boxShadow: AppShadows.bottomNavShadow,
              ),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderLight,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      'Available Rides',
                      style: AppTypography.headlineMedium,
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      itemCount: 3, // Example count
                      itemBuilder: (context, index) {
                        return AppRideCard(
                          driverName: 'Sam Collins',
                          carModel: 'Honda CLS',
                          fromLocation: 'Dongan Hills',
                          toLocation: 'West Brighton',
                          pickupTime: '06:15 AM',
                          arrivalTime: '06:30 AM',
                          price: '₹4.00 per km',
                          seatsAvailable: 2,
                          distanceAway: '3 mins away',
                          onRequest: () {},
                          onCall: () {},
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
