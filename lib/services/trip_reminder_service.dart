import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:copilot/services/auth_service.dart';
import 'package:intl/intl.dart';

/// Service to handle trip reminders for confirmed bookings
class TripReminderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService;
  final AuthService _authService;

  TripReminderService({
    NotificationService? notificationService,
    AuthService? authService,
  })  : _notificationService =
            notificationService ?? NotificationService(),
        _authService = authService ?? AuthService();

  // Reminder intervals: 24 hours, 2 hours, and 30 minutes before ride
  static const List<Duration> reminderIntervals = [
    Duration(hours: 24),
    Duration(hours: 2),
    Duration(minutes: 30),
  ];

  /// Check and send trip reminders for upcoming rides
  Future<void> checkAndSendTripReminders() async {
    final user = _authService.currentUser;
    if (user == null) return;
    try {
      final now = DateTime.now();

      // Get all confirmed bookings
      final confirmedBookings = await _firestore
          .collection('bookings')
          .where('status', isEqualTo: 'confirmed')
          .where('passengerId', isEqualTo: user.uid)
          .get();

      for (final bookingDoc in confirmedBookings.docs) {
        final bookingData = bookingDoc.data();
        final rideId = bookingData['rideId'] as String? ?? '';
        final passengerId = bookingData['passengerId'] as String? ?? '';
        final passengerName =
            bookingData['passengerName'] as String? ?? 'Passenger';

        if (rideId.isEmpty || passengerId.isEmpty) continue;

        // Get ride details
        final rideDoc = await _firestore.collection('rides').doc(rideId).get();
        if (!rideDoc.exists) continue;

        final rideData = rideDoc.data()!;
        final rideDate = (rideData['date'] as Timestamp?)?.toDate();
        final rideTime = rideData['time'] as String? ?? '';
        final departureCity = rideData['departureCity'] as String? ?? '';
        final destinationCity = rideData['destinationCity'] as String? ?? '';

        if (rideDate == null) continue;

        // Combine date and time
        final rideDateTime = _parseRideDateTime(rideDate, rideTime);
        if (rideDateTime == null || rideDateTime.isBefore(now)) continue;

        // Check if reminders should be sent
        for (final interval in reminderIntervals) {
          final reminderTime = rideDateTime.subtract(interval);
          final timeUntilReminder = reminderTime.difference(now);

          // Send reminder if we're within 5 minutes of the reminder time
          if (timeUntilReminder.inMinutes >= 0 &&
              timeUntilReminder.inMinutes <= 5) {
            // Check if reminder was already sent
            final reminderKey =
                'reminder_${interval.inHours}h_${interval.inMinutes % 60}m';
            final lastReminder =
                bookingData['lastReminder'] as Map<String, dynamic>?;
            final lastReminderTime = lastReminder?[reminderKey] as Timestamp?;

            final shouldSend = lastReminderTime == null ||
                lastReminderTime.toDate().isBefore(
                  reminderTime.subtract(const Duration(minutes: 10)),
                );
            if (shouldSend) {
              // Send reminder
              await _sendTripReminder(
                passengerId: passengerId,
                passengerName: passengerName,
                rideId: rideId,
                rideDateTime: rideDateTime,
                departureCity: departureCity,
                destinationCity: destinationCity,
                interval: interval,
              );

              // Mark reminder as sent
              final updatedReminder =
                  Map<String, dynamic>.from(lastReminder ?? {});
              updatedReminder[reminderKey] = Timestamp.now();
              await bookingDoc.reference.update({
                'lastReminder': updatedReminder,
              });
            }
          }
        }
      }
    } catch (e) {
      // Log error but don't throw - reminders are non-critical
      print('Error checking trip reminders: $e');
    }
  }

  Future<void> _sendTripReminder({
    required String passengerId,
    required String passengerName,
    required String rideId,
    required DateTime rideDateTime,
    required String departureCity,
    required String destinationCity,
    required Duration interval,
  }) async {
    String title;
    String body;

    if (interval.inHours >= 24) {
      title = 'Trip Reminder - Tomorrow';
      body =
          'Your ride from $departureCity to $destinationCity is tomorrow at ${DateFormat('h:mm a').format(rideDateTime)}.';
    } else if (interval.inHours >= 2) {
      title = 'Trip Reminder - In 2 Hours';
      body =
          'Your ride from $departureCity to $destinationCity is in 2 hours at ${DateFormat('h:mm a').format(rideDateTime)}.';
    } else {
      title = 'Trip Reminder - In 30 Minutes';
      body =
          'Your ride from $departureCity to $destinationCity is in 30 minutes at ${DateFormat('h:mm a').format(rideDateTime)}. Get ready!';
    }

    await _notificationService.notifyUsers(
      userIds: [passengerId],
      title: title,
      body: body,
      extra: {
        'type': 'trip_reminder',
        'rideId': rideId,
        'rideDateTime': rideDateTime.toIso8601String(),
        'interval': interval.inMinutes.toString(),
      },
    );
  }

  DateTime? _parseRideDateTime(DateTime date, String time) {
    try {
      // Parse time string (e.g., "14:30" or "2:30 PM")
      final timeParts = time.split(':');
      if (timeParts.length < 2) return null;

      int hour = int.tryParse(timeParts[0]) ?? 0;
      final minutePart = timeParts[1].split(' ');
      int minute = int.tryParse(minutePart[0]) ?? 0;

      // Handle AM/PM
      if (minutePart.length > 1) {
        final amPm = minutePart[1].toUpperCase();
        if (amPm == 'PM' && hour != 12) {
          hour += 12;
        } else if (amPm == 'AM' && hour == 12) {
          hour = 0;
        }
      }

      return DateTime(date.year, date.month, date.day, hour, minute);
    } catch (_) {
      return null;
    }
  }
}
