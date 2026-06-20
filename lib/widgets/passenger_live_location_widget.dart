import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/live_location_model.dart';
import 'package:copilot/providers/live_location_provider.dart';
import 'package:copilot/services/directions_service.dart';

class PassengerLiveLocationWidget extends ConsumerStatefulWidget {
  final RideModel ride;

  const PassengerLiveLocationWidget({super.key, required this.ride});

  @override
  ConsumerState<PassengerLiveLocationWidget> createState() =>
      _PassengerLiveLocationWidgetState();
}

class _PassengerLiveLocationWidgetState
    extends ConsumerState<PassengerLiveLocationWidget> {
  final MapController _mapController = MapController();
  Timer? _etaTimer;
  String _etaText = '';

  @override
  void dispose() {
    _etaTimer?.cancel();
    super.dispose();
  }

  Future<void> _updateEta(LatLng? driver) async {
    if (driver == null) return;
    try {
      final ds = DirectionsService();
      final res = await ds.fetchRoute(
        fromLat: driver.latitude,
        fromLng: driver.longitude,
        toLat: widget.ride.departureLat,
        toLng: widget.ride.departureLng,
      );
      final distanceKm = res.distanceKm;
      final avgSpeedKmh = 35.0;
      final hours = distanceKm / (distanceKm > 0 ? avgSpeedKmh : avgSpeedKmh);
      final minutes = (hours * 60).clamp(0, 999).toInt();
      if (mounted) {
        setState(() => _etaText = minutes > 0 ? '$minutes min' : 'arriving');
      }
    } catch (_) {
      // Ignore ETA errors
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveAsync = ref.watch(liveLocationStreamProvider(widget.ride.id));
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.location_on,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Driver Location',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                liveAsync.when(
                  loading: () => const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (live) {
                    if (live?.isSharingActive == true) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'Live',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Map or Message
          liveAsync.when(
            loading: () => Container(
              height: 300,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(),
            ),
            error: (error, stack) => Container(
              height: 300,
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Unable to load location',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please try again later',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                ],
              ),
            ),
            data: (live) {
              // Check for permission denied
              if (live?.permissionDenied == true) {
                return Container(
                  height: 300,
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_off,
                        size: 48,
                        color: Colors.orange[400],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Location Tracking Unavailable',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          live?.permissionError ??
                              'The driver\'s location cannot be shared because location permissions are not enabled on their device.',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Check if sharing is active
              if (live == null || !live.isSharingActive) {
                return Container(
                  height: 300,
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_off,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Driver is not sharing location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'The driver has not enabled location sharing for this ride.',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              // Show map with driver location
              final driver = live.coordinates != null
                  ? LatLng(
                      live.coordinates!.latitude,
                      live.coordinates!.longitude,
                    )
                  : null;
              final pickup = LatLng(
                widget.ride.departureLat,
                widget.ride.departureLng,
              );

              // Update ETA
              if (driver != null) {
                _etaTimer?.cancel();
                _etaTimer = Timer.periodic(
                  const Duration(seconds: 20),
                  (_) => _updateEta(driver),
                );
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _updateEta(driver),
                );
              }

              final center = driver ?? pickup;

              // Update map center smoothly when driver location changes
              if (driver != null && mounted) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  try {
                    _mapController.move(center, _mapController.camera.zoom);
                  } catch (_) {
                    // Ignore errors if map controller is not ready
                  }
                });
              }

              return Column(
                children: [
                  SizedBox(
                    height: 300,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(12),
                        bottomRight: Radius.circular(12),
                      ),
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 13,
                          minZoom: 5,
                          maxZoom: 18,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                            subdomains: const ['a', 'b', 'c'],
                            userAgentPackageName: 'com.coroute.app',
                          ),
                          MarkerLayer(
                            markers: [
                              if (driver != null)
                                Marker(
                                  width: 40,
                                  height: 40,
                                  point: driver,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.blue,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.directions_car,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              Marker(
                                width: 36,
                                height: 36,
                                point: pickup,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.place,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (driver != null && _etaText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        border: Border(
                          top: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 16,
                            color: Colors.grey[700],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'ETA to pickup: $_etaText',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
