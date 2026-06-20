import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:copilot/services/safety_link_service.dart';
import 'package:copilot/services/live_location_service.dart';
import 'package:copilot/services/directions_service.dart';
import 'package:intl/intl.dart';

class PublicSafetyLinkScreen extends ConsumerStatefulWidget {
  final String shareToken;

  const PublicSafetyLinkScreen({super.key, required this.shareToken});

  @override
  ConsumerState<PublicSafetyLinkScreen> createState() =>
      _PublicSafetyLinkScreenState();
}

class _PublicSafetyLinkScreenState
    extends ConsumerState<PublicSafetyLinkScreen> {
  final MapController _mapController = MapController();
  Timer? _refreshTimer;
  Map<String, dynamic>? _tripData;
  Map<String, dynamic>? _liveLocation;
  bool _isLoading = true;
  String _etaText = 'Calculating...';

  @override
  void initState() {
    super.initState();
    _loadTripData();
    // Refresh data every 30 seconds
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadTripData(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTripData() async {
    try {
      final service = SafetyLinkService();
      final tripData = await service.getRideDetailsForSafetyLink(
        widget.shareToken,
      );
      final liveLocation = await service.getLiveLocationForSafetyLink(
        widget.shareToken,
      );

      if (mounted) {
        setState(() {
          _tripData = tripData;
          _liveLocation = liveLocation;
          _isLoading = false;
        });

        // Update ETA if we have live location
        if (_liveLocation != null && _tripData != null) {
          _updateETA();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateETA() async {
    if (_liveLocation == null || _tripData == null) return;

    try {
      final ride = _tripData!['ride'] as Map<String, dynamic>;
      final currentLat = _liveLocation!['latitude'] as double;
      final currentLng = _liveLocation!['longitude'] as double;
      final destLat = ride['destinationLat'] as double;
      final destLng = ride['destinationLng'] as double;

      final ds = DirectionsService();
      final res = await ds.fetchRoute(
        fromLat: currentLat,
        fromLng: currentLng,
        toLat: destLat,
        toLng: destLng,
      );

      final distanceKm = res.distanceKm;
      final avgSpeedKmh = 35.0;
      final hours = distanceKm / (distanceKm > 0 ? avgSpeedKmh : avgSpeedKmh);
      final minutes = (hours * 60).clamp(0, 999).toInt();

      if (mounted) {
        setState(() {
          _etaText = minutes > 0 ? '$minutes min' : 'Arriving';
        });
      }
    } catch (_) {
      // Ignore ETA errors
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Trip Status'),
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_tripData == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Trip Status'),
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text('No Active Trip', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'This person is not currently on an active trip.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final ride = _tripData!['ride'] as Map<String, dynamic>;
    final user = _tripData!['user'] as Map<String, dynamic>;
    final role = _tripData!['role'] as String;
    final isActive = _tripData!['isActive'] as bool;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Status'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // User Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              color: theme.colorScheme.primary.withOpacity(0.1),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: theme.colorScheme.primary,
                    backgroundImage:
                        user['photo'] != null &&
                            user['photo'].toString().isNotEmpty
                        ? NetworkImage(user['photo'].toString())
                        : null,
                    child:
                        user['photo'] == null ||
                            user['photo'].toString().isEmpty
                        ? Icon(Icons.person, size: 32, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user['name'] ?? 'User',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          role == 'driver' ? 'Driver' : 'Passenger',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.green : Colors.grey,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isActive ? 'Active' : 'Inactive',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Trip Details
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Trip Details',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTripDetailRow(
                    theme,
                    Icons.location_on,
                    'From',
                    ride['departureAddress'] ??
                        ride['departureCity'] ??
                        'Unknown',
                  ),
                  const SizedBox(height: 12),
                  _buildTripDetailRow(
                    theme,
                    Icons.location_on,
                    'To',
                    ride['destinationAddress'] ??
                        ride['destinationCity'] ??
                        'Unknown',
                  ),
                  const SizedBox(height: 12),
                  _buildTripDetailRow(
                    theme,
                    Icons.calendar_today,
                    'Date',
                    _formatDate(ride['date']),
                  ),
                  const SizedBox(height: 12),
                  _buildTripDetailRow(
                    theme,
                    Icons.access_time,
                    'Time',
                    ride['time'] ?? 'Unknown',
                  ),
                  if (_liveLocation != null &&
                      _liveLocation!['isSharingActive'] == true) ...[
                    const SizedBox(height: 12),
                    _buildTripDetailRow(
                      theme,
                      Icons.timer,
                      'ETA',
                      _etaText,
                      valueColor: Colors.green,
                    ),
                  ],
                ],
              ),
            ),

            // Map
            if (_liveLocation != null &&
                _liveLocation!['isSharingActive'] == true) ...[
              Container(
                height: 300,
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: LatLng(
                        _liveLocation!['latitude'] as double,
                        _liveLocation!['longitude'] as double,
                      ),
                      initialZoom: 13,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.copilot.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(
                              _liveLocation!['latitude'] as double,
                              _liveLocation!['longitude'] as double,
                            ),
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.location_on,
                              color: theme.colorScheme.primary,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ] else
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(Icons.location_off, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'Location Not Available',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Live location sharing is not currently active',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

            // Last Updated
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Last updated: ${_formatLastUpdated(_tripData!['lastUpdated'])}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripDetailRow(
    ThemeData theme,
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(dynamic dateValue) {
    try {
      if (dateValue is String) {
        final date = DateTime.parse(dateValue);
        return DateFormat('MMM dd, yyyy').format(date);
      }
      return dateValue.toString();
    } catch (_) {
      return dateValue.toString();
    }
  }

  String _formatLastUpdated(String? lastUpdated) {
    if (lastUpdated == null) return 'Unknown';
    try {
      final date = DateTime.parse(lastUpdated);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
      } else {
        return DateFormat('MMM dd, yyyy HH:mm').format(date);
      }
    } catch (_) {
      return lastUpdated;
    }
  }
}
