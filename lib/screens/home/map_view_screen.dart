import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:copilot/providers/ride_provider.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/screens/rides/ride_detail_screen.dart';
import 'package:copilot/widgets/location_search_field.dart';
import 'package:copilot/models/place_suggestion.dart';
import 'package:intl/intl.dart';
import 'package:copilot/utils/pricing.dart';
import 'package:url_launcher/url_launcher.dart';

class MapViewScreen extends ConsumerStatefulWidget {
  const MapViewScreen({super.key});

  @override
  ConsumerState<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends ConsumerState<MapViewScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  LatLng? _currentLocation;
  PlaceSuggestion? _searchPlace;

  @override
  void initState() {
    super.initState();
    // Default location (can be replaced with actual GPS location)
    _currentLocation = const LatLng(
      40.6032,
      -74.0662,
    ); // Example: Staten Island area
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _callDriver(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to make phone call')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ridesAsync = ref.watch(allRidesProvider);

    return Scaffold(
      body: Column(
        children: [
          // Map Section
          Expanded(
            flex: 2,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter:
                        _currentLocation ?? const LatLng(40.6032, -74.0662),
                    initialZoom: 13.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.copilot',
                    ),
                    MarkerLayer(
                      markers: ridesAsync.when(
                        data: (rides) => rides.take(10).map((ride) {
                          return Marker(
                            point: LatLng(ride.departureLat, ride.departureLng),
                            width: 40,
                            height: 40,
                            child: Container(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.directions_car,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          );
                        }).toList(),
                        loading: () => [],
                        error: (_, __) => [],
                      ),
                    ),
                  ],
                ),
                // Search Bar Overlay
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: LocationSearchField(
                      controller: _searchController,
                      hintText: 'Where are you going?',
                      icon: Icons.search,
                      onSelected: (place) {
                        setState(() {
                          _searchPlace = place;
                          if (place != null) {
                            _currentLocation = LatLng(
                              place.latitude,
                              place.longitude,
                            );
                            _mapController.move(_currentLocation!, 13.0);
                          }
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Nearby Rides List
          Expanded(
            flex: 1,
            child: Container(
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Nearby Rides',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ridesAsync.when(
                      data: (rides) {
                        if (rides.isEmpty) {
                          return Center(
                            child: Text(
                              'No nearby rides available',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: rides.length,
                          itemBuilder: (context, index) {
                            final ride = rides[index];
                            return _buildNearbyRideCard(ride, theme);
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, stack) =>
                          Center(child: Text('Error loading rides: $err')),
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

  Widget _buildNearbyRideCard(RideModel ride, ThemeData theme) {
    final distanceKm = haversineKm(
      lat1: ride.departureLat,
      lon1: ride.departureLng,
      lat2: ride.destinationLat,
      lon2: ride.destinationLng,
    );
    final maxPrice = computeMaxPricePerSeat(
      distanceKm: distanceKm,
      seats: ride.availableSeats,
    );
    final displayPrice = (maxPrice > 0)
        ? (ride.pricePerSeat <= maxPrice ? ride.pricePerSeat : maxPrice)
        : ride.pricePerSeat;

    // Calculate estimated time to pickup (mock calculation)
    final estimatedMinutes = (ride.hashCode % 5) + 1; // Mock: 1-5 minutes

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RideDetailScreen(ride: ride)),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                  child: ride.driverPhoto.isEmpty
                      ? Icon(
                          Icons.person,
                          color: theme.colorScheme.primary,
                          size: 20,
                        )
                      : null,
                  backgroundImage: ride.driverPhoto.isNotEmpty
                      ? NetworkImage(ride.driverPhoto)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ride.driverName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ride.departureCity} → ${ride.destinationCity}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Text(
                  '₹${displayPrice.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${ride.time}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(width: 16),
                Icon(Icons.people, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${ride.availableSeats} Seats',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(width: 16),
                Icon(Icons.timer, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '$estimatedMinutes mins',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RideDetailScreen(ride: ride),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.colorScheme.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Request'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () {
                    // TODO: Get driver phone number from user data
                    _callDriver('+1234567890');
                  },
                  icon: Icon(Icons.phone, color: theme.colorScheme.primary),
                  style: IconButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
