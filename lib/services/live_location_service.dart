import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:copilot/models/live_location_model.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/booking_service.dart';
import 'package:copilot/services/notification_service.dart';

final liveLocationServiceProvider = Provider<LiveLocationService>((ref) {
  final auth = ref.read(authServiceProvider);
  return LiveLocationService(auth: auth);
});

class LiveLocationService {
  final AuthService auth;
  final _firestore = FirebaseFirestore.instance;
  StreamSubscription<Position>? _positionSub;

  LiveLocationService({required this.auth});

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('live_locations');

  Stream<LiveLocationModel?> watchForRide(String rideId) {
    return _col.doc(rideId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return LiveLocationModel.fromJson(snap.data()!);
    });
  }

  Future<LiveLocationModel?> getForRide(String rideId) async {
    final doc = await _col.doc(rideId).get();
    if (!doc.exists) return null;
    return LiveLocationModel.fromJson(doc.data()!);
  }

  Future<void> startSharing({
    required String rideId,
    List<String>? passengerIds,
  }) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Request permissions
    final perm = await _ensureLocationPermission();
    if (!perm) {
      // Disable sharing and notify users
      final errorMessage =
          'Location permission denied. Please enable location access in device settings.';
      await _col.doc(rideId).set({
        'is_sharing_active': false,
        'permission_denied': true,
        'permission_error': errorMessage,
      }, SetOptions(merge: true));

      // Notify driver and passengers
      try {
        final bookingService = BookingService();
        final confirmedPassengerIds = await bookingService
            .getConfirmedPassengerIdsForRide(rideId);
        final notificationService = NotificationService();

        // Notify driver
        await notificationService.notifyUsers(
          userIds: [user.uid],
          title: 'Location Sharing Disabled',
          body: errorMessage,
          extra: {'type': 'location_permission_denied', 'rideId': rideId},
        );

        // Notify passengers
        if (confirmedPassengerIds.isNotEmpty) {
          await notificationService.notifyUsers(
            userIds: confirmedPassengerIds,
            title: 'Location Tracking Unavailable',
            body:
                'The driver\'s location cannot be shared because location permissions are not enabled.',
            extra: {'type': 'location_tracking_unavailable', 'rideId': rideId},
          );
        }
      } catch (_) {
        // Ignore notification errors
      }

      throw Exception('Location permission denied');
    }

    // If passengerIds not provided, fetch confirmed passengers for this ride
    List<String> confirmedPassengerIds = passengerIds ?? [];
    if (passengerIds == null) {
      try {
        final bookingService = BookingService();
        confirmedPassengerIds = await bookingService
            .getConfirmedPassengerIdsForRide(rideId);
      } catch (_) {
        // If we can't fetch, continue with empty list
      }
    }

    // Get current position to initialize
    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (_) {}

    await _col.doc(rideId).set({
      'ride_id': rideId,
      'driver_id': user.uid,
      'passenger_ids': confirmedPassengerIds,
      'coordinates': pos != null ? GeoPoint(pos.latitude, pos.longitude) : null,
      'timestamp': FieldValue.serverTimestamp(),
      'is_sharing_active': true,
      'permission_denied': false, // Clear any previous permission errors
    }, SetOptions(merge: true));

    // Notify passengers that location sharing is enabled
    if (confirmedPassengerIds.isNotEmpty) {
      try {
        final notificationService = NotificationService();
        await notificationService.notifyUsers(
          userIds: confirmedPassengerIds,
          title: 'Location Sharing Enabled',
          body:
              'The driver has enabled live location sharing. You can now track their location in real-time.',
          extra: {'type': 'location_sharing_enabled', 'rideId': rideId},
        );
      } catch (_) {
        // Ignore notification errors
      }
    }

    // Start background/foreground stream updates every ~10 seconds
    await _startPositionStream(rideId: rideId);
  }

  Future<void> stopSharing({required String rideId}) async {
    _positionSub?.cancel();
    _positionSub = null;

    // Get current passenger list before stopping
    List<String> passengerIds = [];
    try {
      final doc = await _col.doc(rideId).get();
      if (doc.exists) {
        final data = doc.data()!;
        passengerIds = ((data['passenger_ids'] ?? []) as List)
            .map((e) => e.toString())
            .toList();
      }
    } catch (_) {}

    await _col.doc(rideId).set({
      'is_sharing_active': false,
    }, SetOptions(merge: true));

    // Notify passengers that location sharing is disabled
    if (passengerIds.isNotEmpty) {
      try {
        final notificationService = NotificationService();
        await notificationService.notifyUsers(
          userIds: passengerIds,
          title: 'Location Sharing Disabled',
          body: 'The driver has disabled live location sharing.',
          extra: {'type': 'location_sharing_disabled', 'rideId': rideId},
        );
      } catch (_) {
        // Ignore notification errors
      }
    }
  }

  Future<void> _startPositionStream({required String rideId}) async {
    await _positionSub?.cancel();
    final settings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 25, // meters to reduce noise and battery
      timeLimit: null,
    );
    _positionSub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) async {
        try {
          // Update passenger list to include newly confirmed passengers
          final bookingService = BookingService();
          final confirmedPassengerIds = await bookingService
              .getConfirmedPassengerIdsForRide(rideId);

          await _col.doc(rideId).set({
            'coordinates': GeoPoint(pos.latitude, pos.longitude),
            'timestamp': FieldValue.serverTimestamp(),
            'is_sharing_active': true,
            'passenger_ids': confirmedPassengerIds, // Update passenger list
            'permission_denied': false, // Clear any previous permission errors
          }, SetOptions(merge: true));
        } catch (e) {
          // If permission error occurs during streaming, disable sharing
          if (e.toString().contains('permission') ||
              e.toString().contains('denied')) {
            final errorMessage =
                'Location permission was revoked. Please enable location access in device settings.';
            await _col.doc(rideId).set({
              'is_sharing_active': false,
              'permission_denied': true,
              'permission_error': errorMessage,
            }, SetOptions(merge: true));

            // Notify driver and passengers
            try {
              final bookingService = BookingService();
              final confirmedPassengerIds = await bookingService
                  .getConfirmedPassengerIdsForRide(rideId);
              final notificationService = NotificationService();
              final user = auth.currentUser;

              if (user != null) {
                // Notify driver
                await notificationService.notifyUsers(
                  userIds: [user.uid],
                  title: 'Location Sharing Disabled',
                  body: errorMessage,
                  extra: {
                    'type': 'location_permission_revoked',
                    'rideId': rideId,
                  },
                );

                // Notify passengers
                if (confirmedPassengerIds.isNotEmpty) {
                  await notificationService.notifyUsers(
                    userIds: confirmedPassengerIds,
                    title: 'Location Tracking Unavailable',
                    body:
                        'The driver\'s location cannot be shared because location permissions were revoked.',
                    extra: {
                      'type': 'location_tracking_unavailable',
                      'rideId': rideId,
                    },
                  );
                }
              }
            } catch (_) {
              // Ignore notification errors
            }
          }
        }
      },
      onError: (error) async {
        // Handle stream errors (e.g., permission revoked)
        if (error.toString().contains('permission') ||
            error.toString().contains('denied')) {
          final errorMessage =
              'Location permission was revoked. Please enable location access in device settings.';
          await _col.doc(rideId).set({
            'is_sharing_active': false,
            'permission_denied': true,
            'permission_error': errorMessage,
          }, SetOptions(merge: true));

          // Notify driver and passengers
          try {
            final bookingService = BookingService();
            final confirmedPassengerIds = await bookingService
                .getConfirmedPassengerIdsForRide(rideId);
            final notificationService = NotificationService();
            final user = auth.currentUser;

            if (user != null) {
              // Notify driver
              await notificationService.notifyUsers(
                userIds: [user.uid],
                title: 'Location Sharing Disabled',
                body: errorMessage,
                extra: {
                  'type': 'location_permission_revoked',
                  'rideId': rideId,
                },
              );

              // Notify passengers
              if (confirmedPassengerIds.isNotEmpty) {
                await notificationService.notifyUsers(
                  userIds: confirmedPassengerIds,
                  title: 'Location Tracking Unavailable',
                  body:
                      'The driver\'s location cannot be shared because location permissions were revoked.',
                  extra: {
                    'type': 'location_tracking_unavailable',
                    'rideId': rideId,
                  },
                );
              }
            }
          } catch (_) {
            // Ignore notification errors
          }
        }
      },
    );
  }

  /// Update passenger list for an active sharing session
  Future<void> updatePassengerList({required String rideId}) async {
    try {
      final bookingService = BookingService();
      final confirmedPassengerIds = await bookingService
          .getConfirmedPassengerIdsForRide(rideId);

      await _col.doc(rideId).set({
        'passenger_ids': confirmedPassengerIds,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<bool> _ensureLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // On mobile, prompt to enable
      await Geolocator.openLocationSettings();
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return false;
    }
    // Try to upgrade to always if possible for background continuity
    if (permission == LocationPermission.whileInUse) {
      final upgraded = await Geolocator.requestPermission();
      if (upgraded == LocationPermission.deniedForever) return false;
    }
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      return false;
    }
    return true;
  }
}
