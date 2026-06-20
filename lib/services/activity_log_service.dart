import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/activity_log_model.dart';

class ActivityLogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new activity log entry
  Future<String> logActivity(ActivityLogModel log) async {
    try {
      final docRef = await _firestore
          .collection('rides')
          .doc(log.rideId)
          .collection('activity_logs')
          .add(log.toJson());
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Get activity logs for a ride (real-time stream)
  Stream<List<ActivityLogModel>> getActivityLogs(String rideId) {
    return _firestore
        .collection('rides')
        .doc(rideId)
        .collection('activity_logs')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ActivityLogModel.fromJson(doc.data()))
          .toList();
    });
  }

  /// Get activity logs for a ride (one-time fetch)
  Future<List<ActivityLogModel>> getActivityLogsOnce(String rideId) async {
    try {
      final snapshot = await _firestore
          .collection('rides')
          .doc(rideId)
          .collection('activity_logs')
          .orderBy('timestamp', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => ActivityLogModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Log a booking request
  Future<void> logBookingRequest({
    required String rideId,
    required String bookingId,
    required String passengerId,
    required String passengerName,
    required int seatsBooked,
    String? passengerMessage,
  }) async {
    await logActivity(ActivityLogModel(
      id: '',
      rideId: rideId,
      bookingId: bookingId,
      type: ActivityLogType.bookingRequested,
      actorId: passengerId,
      actorName: passengerName,
      actorRole: 'passenger',
      description: '$passengerName requested $seatsBooked seat(s)',
      metadata: {
        'seatsBooked': seatsBooked,
        if (passengerMessage != null && passengerMessage.isNotEmpty)
          'message': passengerMessage,
      },
      timestamp: DateTime.now(),
    ));
  }

  /// Log a booking approval
  Future<void> logBookingApproval({
    required String rideId,
    required String bookingId,
    required String driverId,
    required String driverName,
    required String passengerName,
    required int seatsBooked,
  }) async {
    await logActivity(ActivityLogModel(
      id: '',
      rideId: rideId,
      bookingId: bookingId,
      type: ActivityLogType.bookingApproved,
      actorId: driverId,
      actorName: driverName,
      actorRole: 'driver',
      description: '$driverName approved $passengerName\'s booking request',
      metadata: {
        'passengerName': passengerName,
        'seatsBooked': seatsBooked,
      },
      timestamp: DateTime.now(),
    ));
  }

  /// Log a booking rejection
  Future<void> logBookingRejection({
    required String rideId,
    required String bookingId,
    required String driverId,
    required String driverName,
    required String passengerName,
    String? rejectionReason,
  }) async {
    await logActivity(ActivityLogModel(
      id: '',
      rideId: rideId,
      bookingId: bookingId,
      type: ActivityLogType.bookingRejected,
      actorId: driverId,
      actorName: driverName,
      actorRole: 'driver',
      description: '$driverName rejected $passengerName\'s booking request',
      metadata: {
        'passengerName': passengerName,
        if (rejectionReason != null && rejectionReason.isNotEmpty)
          'reason': rejectionReason,
      },
      timestamp: DateTime.now(),
    ));
  }

  /// Log a booking cancellation by passenger
  Future<void> logBookingCancellationByPassenger({
    required String rideId,
    required String bookingId,
    required String passengerId,
    required String passengerName,
    required int seatsBooked,
  }) async {
    await logActivity(ActivityLogModel(
      id: '',
      rideId: rideId,
      bookingId: bookingId,
      type: ActivityLogType.bookingCancelledByPassenger,
      actorId: passengerId,
      actorName: passengerName,
      actorRole: 'passenger',
      description: '$passengerName cancelled their booking',
      metadata: {
        'seatsBooked': seatsBooked,
      },
      timestamp: DateTime.now(),
    ));
  }

  /// Log a booking cancellation by driver
  Future<void> logBookingCancellationByDriver({
    required String rideId,
    required String bookingId,
    required String driverId,
    required String driverName,
    required String passengerName,
    required int seatsBooked,
    String? cancellationReason,
  }) async {
    await logActivity(ActivityLogModel(
      id: '',
      rideId: rideId,
      bookingId: bookingId,
      type: ActivityLogType.bookingCancelledByDriver,
      actorId: driverId,
      actorName: driverName,
      actorRole: 'driver',
      description: '$driverName cancelled $passengerName\'s booking',
      metadata: {
        'passengerName': passengerName,
        'seatsBooked': seatsBooked,
        if (cancellationReason != null && cancellationReason.isNotEmpty)
          'reason': cancellationReason,
      },
      timestamp: DateTime.now(),
    ));
  }

  /// Log a booking cancellation by system
  Future<void> logBookingCancellationBySystem({
    required String rideId,
    required String bookingId,
    required String passengerName,
    required int seatsBooked,
  }) async {
    await logActivity(ActivityLogModel(
      id: '',
      rideId: rideId,
      bookingId: bookingId,
      type: ActivityLogType.bookingCancelledBySystem,
      actorId: 'system',
      actorName: 'System',
      actorRole: 'system',
      description: '$passengerName\'s booking request expired',
      metadata: {
        'passengerName': passengerName,
        'seatsBooked': seatsBooked,
      },
      timestamp: DateTime.now(),
    ));
  }
}

