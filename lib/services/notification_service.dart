import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/app_notification.dart';
import 'package:copilot/services/auth_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService;

  NotificationService({AuthService? authService})
      : _authService = authService ?? AuthService();

  CollectionReference<Map<String, dynamic>> _userNotifications(String userId) {
    return _firestore.collection('users').doc(userId).collection('notifications');
  }

  /// Writes in-app notifications for multiple recipients under
  /// users/{userId}/notifications to comply with security rules.
  Future<void> notifyUsers({
    required List<String> userIds,
    required String title,
    required String body,
    String type = 'general',
    Map<String, dynamic>? extra,
  }) async {
    if (userIds.isEmpty) return;
    final sender = _authService.currentUser;
    if (sender == null) return;
    final senderId = sender.uid;
    final batch = _firestore.batch();
    final now = Timestamp.now();

    for (final uid in userIds.toSet()) {
      if (uid.isEmpty) continue;
      final ref = _userNotifications(uid).doc();
      final data = {
        'id': ref.id,
        'userId': uid,
        'recipientId': uid,
        'title': title,
        'body': body,
        'type': type,
        'read': false,
        'createdAt': now,
        'senderId': senderId,
      };
      if (extra != null && extra.isNotEmpty) {
        data['extra'] = extra;
      }
      batch.set(ref, data);
    }
    await batch.commit();
  }

  Stream<List<AppNotification>> streamNotifications(String userId) {
    return _userNotifications(userId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppNotification.fromJson(doc.data()))
              .toList(),
        );
  }

  Future<void> markAsRead(String userId, String notificationId) async {
    await _userNotifications(userId).doc(notificationId).update({
      'read': true,
      'readAt': Timestamp.now(),
    });
  }

  Future<void> markAllAsRead(String userId) async {
    final unreadSnapshot = await _userNotifications(userId)
        .where('read', isEqualTo: false)
        .limit(50)
        .get();
    if (unreadSnapshot.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unreadSnapshot.docs) {
      batch.update(doc.reference, {
        'read': true,
        'readAt': Timestamp.now(),
      });
    }
    await batch.commit();
  }

  Future<void> clearNotifications(String userId) async {
    final snapshot = await _userNotifications(userId).limit(50).get();
    if (snapshot.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  /// Helper to notify passengers that a ride has been rescheduled and their bookings were cancelled.
  Future<void> notifyRideRescheduled({
    required String rideId,
    required List<String> passengerIds,
    required DateTime oldDateTime,
    required DateTime newDateTime,
  }) async {
    final title = 'Ride rescheduled';
    final body =
        'Driver changed date/time of your ride. Please search and book again.';
    await notifyUsers(
      userIds: passengerIds,
      title: title,
      body: body,
      type: 'ride_rescheduled',
      extra: {
        'rideId': rideId,
        'oldDate': oldDateTime.toIso8601String(),
        'newDate': newDateTime.toIso8601String(),
      },
    );
  }
}
