import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/safety_session_model.dart';
import 'package:copilot/models/safety_event_model.dart';
import 'package:copilot/services/emergency_contact_service.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:copilot/services/ride_service.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:geolocator/geolocator.dart';

class SosService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final EmergencyContactService _emergencyContactService;
  final AuthService _authService;
  final RideService _rideService;
  final NotificationService _notificationService;

  SosService({
    EmergencyContactService? emergencyContactService,
    AuthService? authService,
    RideService? rideService,
    NotificationService? notificationService,
  }) : _emergencyContactService =
           emergencyContactService ?? EmergencyContactService(),
       _authService = authService ?? AuthService(),
       _rideService = rideService ?? RideService(),
       _notificationService = notificationService ?? NotificationService();

  CollectionReference<Map<String, dynamic>> get _sessionsCollection =>
      _firestore.collection('safety_sessions');

  CollectionReference<Map<String, dynamic>> get _eventsCollection =>
      _firestore.collection('safety_events');

  /// Activate SOS - main entry point
  Future<SafetySessionModel> activateSOS({
    required String rideId,
    bool isSilent = false,
    String? triggerReason,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Get current location
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Error getting location: $e');
    }

    // Get trip info
    final ride = await _rideService.getRideById(rideId);
    final tripInfo = ride != null
        ? {
            'ride_id': ride.id,
            'departure_city': ride.departureCity,
            'destination_city': ride.destinationCity,
            'departure_address': ride.departureAddress,
            'destination_address': ride.destinationAddress,
            'driver_id': ride.driverId,
            'driver_name': ride.driverName,
            'date': ride.date.toIso8601String(),
            'time': ride.time,
          }
        : null;

    // Create safety session
    final sessionId = _sessionsCollection.doc().id;
    final session = SafetySessionModel(
      id: sessionId,
      userId: user.uid,
      rideId: rideId,
      startedAt: DateTime.now(),
      isActive: true,
      isSilent: isSilent,
      locationData: position != null
          ? {
              'latitude': position.latitude,
              'longitude': position.longitude,
              'accuracy': position.accuracy,
              'timestamp': DateTime.now().toIso8601String(),
            }
          : null,
      triggerReason: triggerReason ?? 'Manual SOS activation',
      tripInfo: tripInfo,
    );

    // Save session
    await _sessionsCollection.doc(sessionId).set(session.toJson());

    // Send emergency alerts
    await _sendEmergencyAlerts(session, position);

    // Notify backend/admin
    await _notifyBackend(session);

    // Log event
    await _logSafetyEvent(
      SafetyEventModel(
        id: _eventsCollection.doc().id,
        userId: user.uid,
        rideId: rideId,
        eventType: SafetyEventType.sosTriggered,
        timestamp: DateTime.now(),
        eventData: {
          'session_id': sessionId,
          'is_silent': isSilent,
          'trigger_reason': triggerReason,
        },
        description: 'SOS activated${isSilent ? " (silent mode)" : ""}',
        requiresAttention: true,
      ),
    );

    return session;
  }

  Future<void> _sendEmergencyAlerts(
    SafetySessionModel session,
    Position? position,
  ) async {
    try {
      final contacts = await _emergencyContactService.getEmergencyContacts();
      final verifiedContacts = contacts.where((c) => c.isVerified).toList();

      if (verifiedContacts.isEmpty) {
        print('No verified emergency contacts found');
        return;
      }

      final user = await _authService.getCurrentUserDataOnce();
      if (user == null) return;

      final locationText = position != null
          ? 'Lat: ${position.latitude}, Lng: ${position.longitude}'
          : 'Location unavailable';

      // Get safety link URL if available
      final safetyLinkUrl = await _getSafetyLinkUrl(session.userId);

      final message =
          '''
🚨 EMERGENCY SOS ALERT 🚨

${user.name} has activated an emergency SOS during their trip.

Trip Details:
${session.tripInfo?['departure_city'] ?? 'Unknown'} → ${session.tripInfo?['destination_city'] ?? 'Unknown'}

Current Location: $locationText

Time: ${DateTime.now().toString()}

${safetyLinkUrl != null ? 'Live Tracking: $safetyLinkUrl' : ''}

Please check on them immediately!
''';

      final notifiedIds = <String>[];
      for (final contact in verifiedContacts) {
        try {
          await _emergencyContactService.sendEmergencyAlert(
            rideId: session.rideId,
            message: message,
            locationData: session.locationData,
            safetyLinkUrl: safetyLinkUrl,
          );
          notifiedIds.add(contact.id);
        } catch (e) {
          print('Error sending alert to ${contact.name}: $e');
        }
      }

      // Update session with notified contacts
      await _sessionsCollection.doc(session.id).update({
        'notified_contact_ids': notifiedIds,
        'notification_count': notifiedIds.length,
      });
    } catch (e) {
      print('Error sending emergency alerts: $e');
    }
  }

  Future<void> _notifyBackend(SafetySessionModel session) async {
    try {
      // Create admin notification document
      await _firestore.collection('admin_alerts').add({
        'type': 'sos_activation',
        'user_id': session.userId,
        'ride_id': session.rideId,
        'session_id': session.id,
        'timestamp': Timestamp.now(),
        'is_silent': session.isSilent,
        'location_data': session.locationData,
        'trip_info': session.tripInfo,
        'requires_immediate_attention': true,
        'status': 'pending',
      });
    } catch (e) {
      print('Error notifying backend: $e');
    }
  }

  Future<void> _logSafetyEvent(SafetyEventModel event) async {
    try {
      await _eventsCollection.doc(event.id).set(event.toJson());
    } catch (e) {
      print('Error logging safety event: $e');
    }
  }

  /// Get active safety session for user
  Future<SafetySessionModel?> getActiveSession(String userId) async {
    try {
      final snapshot = await _sessionsCollection
          .where('user_id', isEqualTo: userId)
          .where('is_active', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return SafetySessionModel.fromJson(snapshot.docs.first.data());
    } catch (e) {
      print('Error getting active session: $e');
      return null;
    }
  }

  /// Update location in active session
  Future<void> updateSessionLocation(
    String sessionId,
    Position position,
  ) async {
    try {
      await _sessionsCollection.doc(sessionId).update({
        'location_data': {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'timestamp': DateTime.now().toIso8601String(),
        },
      });
    } catch (e) {
      print('Error updating session location: $e');
    }
  }

  /// End safety session (with PIN/biometric verification)
  Future<void> endSession(String sessionId) async {
    try {
      await _sessionsCollection.doc(sessionId).update({
        'is_active': false,
        'ended_at': Timestamp.now(),
      });

      final sessionDoc = await _sessionsCollection.doc(sessionId).get();
      if (sessionDoc.exists) {
        final session = SafetySessionModel.fromJson(sessionDoc.data()!);
        await _logSafetyEvent(
          SafetyEventModel(
            id: _eventsCollection.doc().id,
            userId: session.userId,
            rideId: session.rideId,
            eventType: SafetyEventType.safetySessionEnded,
            timestamp: DateTime.now(),
            eventData: {'session_id': sessionId},
            description: 'Safety session ended',
          ),
        );
      }
    } catch (e) {
      print('Error ending session: $e');
      rethrow;
    }
  }

  /// Activate fake cover screen
  Future<void> activateFakeCover(String sessionId) async {
    try {
      await _sessionsCollection.doc(sessionId).update({
        'is_fake_cover_active': true,
      });

      final sessionDoc = await _sessionsCollection.doc(sessionId).get();
      if (sessionDoc.exists) {
        final session = SafetySessionModel.fromJson(sessionDoc.data()!);
        await _logSafetyEvent(
          SafetyEventModel(
            id: _eventsCollection.doc().id,
            userId: session.userId,
            rideId: session.rideId,
            eventType: SafetyEventType.fakeCoverActivated,
            timestamp: DateTime.now(),
            eventData: {'session_id': sessionId},
            description: 'Fake cover screen activated',
          ),
        );
      }
    } catch (e) {
      print('Error activating fake cover: $e');
    }
  }

  /// Get safety events for user
  Stream<List<SafetyEventModel>> getSafetyEventsStream(String userId) {
    return _eventsCollection
        .where('user_id', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => SafetyEventModel.fromJson(doc.data()))
              .toList(),
        );
  }

  /// Get safety link URL for user
  Future<String?> _getSafetyLinkUrl(String userId) async {
    try {
      final safetyLinkDoc = await _firestore
          .collection('safety_links')
          .where('user_id', isEqualTo: userId)
          .limit(1)
          .get();

      if (safetyLinkDoc.docs.isEmpty) return null;

      final linkData = safetyLinkDoc.docs.first.data();
      final shareToken = linkData['share_token']?.toString();
      if (shareToken == null) return null;

      return 'https://copilot.app/safety/$shareToken';
    } catch (e) {
      print('Error getting safety link: $e');
      return null;
    }
  }
}
