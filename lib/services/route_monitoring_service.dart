import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/services/directions_service.dart';
import 'package:copilot/services/sos_service.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:copilot/services/auth_service.dart';

class RouteMonitoringService {
  final SosService _sosService;
  final NotificationService _notificationService;
  final AuthService _authService;
  final DirectionsService _directionsService;

  Timer? _monitoringTimer;
  Position? _lastPosition;
  DateTime? _lastPositionUpdate;
  bool _isMonitoring = false;

  RouteMonitoringService({
    SosService? sosService,
    NotificationService? notificationService,
    AuthService? authService,
    DirectionsService? directionsService,
  }) : _sosService = sosService ?? SosService(),
       _notificationService = notificationService ?? NotificationService(),
       _authService = authService ?? AuthService(),
       _directionsService = directionsService ?? DirectionsService();

  /// Start monitoring route for deviations
  void startMonitoring({
    required RideModel ride,
    required Function(bool isSafe) onDeviationDetected,
    required Function() onLocationSharingDisabled,
  }) {
    if (_isMonitoring) return;

    _isMonitoring = true;
    _monitoringTimer = Timer.periodic(const Duration(seconds: 30), (
      timer,
    ) async {
      try {
        await _checkRouteDeviation(ride, onDeviationDetected);
        await _checkLocationSharing(ride, onLocationSharingDisabled);
        await _checkStationaryDanger(ride);
        await _checkGpsSignal();
      } catch (e) {
        print('Error in route monitoring: $e');
      }
    });
  }

  void stopMonitoring() {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
    _isMonitoring = false;
  }

  Future<void> _checkRouteDeviation(
    RideModel ride,
    Function(bool isSafe) onDeviationDetected,
  ) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Calculate distance from planned route
      final route = await _directionsService.fetchRoute(
        fromLat: ride.departureLat,
        fromLng: ride.departureLng,
        toLat: ride.destinationLat,
        toLng: ride.destinationLng,
      );

      // Simple check: if current position is more than 2km from route midpoint
      // In production, use proper route matching algorithm
      final routeMidLat = (ride.departureLat + ride.destinationLat) / 2;
      final routeMidLng = (ride.departureLng + ride.destinationLng) / 2;

      final distanceFromRoute = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        routeMidLat,
        routeMidLng,
      );

      // If deviation > 2km, alert passengers
      if (distanceFromRoute > 2000) {
        final user = _authService.currentUser;
        if (user != null && user.uid == ride.driverId) {
          // Driver deviated - notify passengers
          await _notifyPassengersOfDeviation(ride);
        } else {
          // Passenger detected deviation - prompt safety check
          onDeviationDetected(false);
        }
      }

      _lastPosition = position;
      _lastPositionUpdate = DateTime.now();
    } catch (e) {
      print('Error checking route deviation: $e');
    }
  }

  Future<void> _notifyPassengersOfDeviation(RideModel ride) async {
    try {
      // Get all confirmed passengers
      final passengers = ride.bookedPassengers
          .where((p) => p.bookingStatus == 'confirmed')
          .toList();

      for (final passenger in passengers) {
        await _notificationService.notifyUsers(
          userIds: [passenger.passengerId],
          title: 'Route Deviation Alert',
          body:
              'The driver has deviated from the planned route. Do you feel safe?',
          extra: {
            'type': 'route_deviation',
            'ride_id': ride.id,
            'action': 'safety_check',
          },
        );
      }
    } catch (e) {
      print('Error notifying passengers: $e');
    }
  }

  Future<void> _checkLocationSharing(
    RideModel ride,
    Function() onLocationSharingDisabled,
  ) async {
    // This would check if driver stopped sharing location
    // Implementation depends on live location service
    // For now, this is a placeholder
  }

  Future<void> _checkStationaryDanger(RideModel ride) async {
    if (_lastPosition == null || _lastPositionUpdate == null) return;

    final now = DateTime.now();
    final timeSinceUpdate = now.difference(_lastPositionUpdate!);

    // If stationary for more than 5 minutes, check if in dangerous area
    if (timeSinceUpdate.inMinutes > 5) {
      // Check if current location is in a known dangerous area
      // This would require a database of dangerous zones
      // For now, just log it
      print(
        'Vehicle appears stationary for ${timeSinceUpdate.inMinutes} minutes',
      );
    }
  }

  Future<void> _checkGpsSignal() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // GPS disabled - log event
        final user = _authService.currentUser;
        if (user != null) {
          // Log GPS signal lost event
          print('GPS signal lost or disabled');
        }
      }
    } catch (e) {
      print('Error checking GPS signal: $e');
    }
  }
}
