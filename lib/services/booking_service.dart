import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/services/notification_service.dart';
import 'package:copilot/services/activity_log_service.dart';
import 'package:copilot/services/booking_validation_service.dart';
import 'package:copilot/services/review_service.dart';
import 'package:copilot/services/auth_service.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  final ActivityLogService _activityLogService = ActivityLogService();
  final BookingValidationService _validationService =
      BookingValidationService();
  final ReviewService _reviewService = ReviewService();
  final AuthService _authService;

  BookingService({AuthService? authService})
      : _authService = authService ?? AuthService();

  // Default timeout duration (24 hours)
  static const Duration defaultTimeout = Duration(hours: 24);

  Future<String> createBooking(BookingModel booking) async {
    try {
      final docRef = await _firestore
          .collection('bookings')
          .add(booking.toJson());
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Create a booking request and send notification to driver
  Future<String> createBookingRequest(BookingModel booking) async {
    try {
      // Comprehensive validation
      final validation = await _validationService.validateBookingRequest(
        booking: booking,
      );
      if (!validation.isValid) {
        throw Exception(validation.error ?? 'Invalid booking request');
      }

      // Double-check seat availability with concurrency awareness
      final seatCheck = await _validationService.checkSeatAvailability(
        rideId: booking.rideId,
        requestedSeats: booking.seatsBooked,
      );
      if (!seatCheck.isAvailable) {
        throw Exception(seatCheck.error ?? 'Not enough seats available');
      }

      // Create booking with timeout (24 hours for driver to respond)
      final now = DateTime.now();
      final timeoutAt = now.add(defaultTimeout);
      final bookingData = booking.toJson();
      bookingData['timeoutAt'] = Timestamp.fromDate(timeoutAt);
      final docRef = await _firestore.collection('bookings').add(bookingData);
      await docRef.update({'id': docRef.id});

      // Send notification to driver
      await _notificationService.notifyUsers(
        userIds: [booking.driverId],
        title: 'New Booking Request',
        body:
            '${booking.passengerName} requested ${booking.seatsBooked} seat(s) for your ride',
        extra: {
          'type': 'booking_request',
          'bookingId': docRef.id,
          'rideId': booking.rideId,
        },
      );

      // Send confirmation notification to passenger
      await _notificationService.notifyUsers(
        userIds: [booking.passengerId],
        title: 'Booking Request Sent',
        body:
            'Your booking request for ${booking.seatsBooked} seat(s) has been sent to the driver. You will be notified when they respond.',
        extra: {
          'type': 'booking_request_sent',
          'bookingId': docRef.id,
          'rideId': booking.rideId,
        },
      );

      // Log activity
      await _activityLogService.logBookingRequest(
        rideId: booking.rideId,
        bookingId: docRef.id,
        passengerId: booking.passengerId,
        passengerName: booking.passengerName,
        seatsBooked: booking.seatsBooked,
        passengerMessage: booking.passengerMessage.isNotEmpty
            ? booking.passengerMessage
            : null,
      );

      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Check and auto-cancel expired pending bookings that belong to the
  /// currently authenticated user (as passenger or driver).
  Future<void> checkAndCancelExpiredBookings() async {
    final user = _authService.currentUser;
    if (user == null) return;

    try {
      final now = DateTime.now();
      final pendingAsPassenger = await _firestore
          .collection('bookings')
          .where('status', isEqualTo: 'pending')
          .where('passengerId', isEqualTo: user.uid)
          .get();
      final pendingAsDriver = await _firestore
          .collection('bookings')
          .where('status', isEqualTo: 'pending')
          .where('driverId', isEqualTo: user.uid)
          .get();

      final processed = <String>{};
      final batch = _firestore.batch();
      int batchCount = 0;
      final expiredBookings = <Map<String, dynamic>>[];

      void handleDoc(
        QueryDocumentSnapshot<Map<String, dynamic>> doc,
        bool isDriver,
      ) {
        if (!processed.add(doc.id)) return;
        final data = doc.data();
        final timeoutAt = data['timeoutAt'] as Timestamp?;
        if (timeoutAt == null || timeoutAt.toDate().isAfter(now)) {
          return;
        }

        batch.update(doc.reference, {
          'status': 'cancelled',
          'cancelledBy': 'system',
          'updatedAt': Timestamp.now(),
        });
        batchCount++;
        expiredBookings.add({
          'bookingId': doc.id,
          'rideId': (data['rideId'] ?? '') as String,
          'passengerId': (data['passengerId'] ?? '') as String,
          'passengerName': (data['passengerName'] ?? '') as String,
          'driverId': (data['driverId'] ?? '') as String,
          'seatsBooked': (data['seatsBooked'] ?? 1) as int,
          'departureCity': (data['departureCity'] ?? '') as String,
          'destinationCity': (data['destinationCity'] ?? '') as String,
          'isDriverContext': isDriver,
        });

      }

      for (final doc in pendingAsPassenger.docs) {
        handleDoc(doc, false);
      }
      for (final doc in pendingAsDriver.docs) {
        handleDoc(doc, true);
      }

      if (batchCount > 0) {
        await batch.commit();
      }

      if (expiredBookings.isEmpty) return;

      final passengerMessages = <String, List<String>>{};
      for (final info in expiredBookings) {
        final passengerId = info['passengerId'] as String;
        final departureCity = info['departureCity'] as String;
        final destinationCity = info['destinationCity'] as String;
        if (passengerId.isNotEmpty) {
          passengerMessages.putIfAbsent(passengerId, () => []).add(
                'Your booking request for $departureCity → $destinationCity expired because it was not accepted in time.',
              );
        }

        await _activityLogService.logBookingCancellationBySystem(
          rideId: info['rideId'] as String,
          bookingId: info['bookingId'] as String,
          passengerName: info['passengerName'] as String,
          seatsBooked: info['seatsBooked'] as int,
        );
      }

      for (final entry in passengerMessages.entries) {
        await _notificationService.notifyUsers(
          userIds: [entry.key],
          title: 'Booking Request Expired',
          body: entry.value.join('\n'),
          extra: {'type': 'booking_expired'},
        );
      }
    } catch (e) {
      // Log error but don't throw - this is a background process
      print('Error checking expired bookings: $e');
    }
  }

  Stream<List<BookingModel>> getBookingsByPassenger(String passengerId) {
    // Avoid composite index requirement by removing orderBy from the query.
    // We'll sort on the client by date desc.
    return _firestore
        .collection('bookings')
        .where('passengerId', isEqualTo: passengerId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => BookingModel.fromJson(doc.data()))
              .toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  Stream<List<BookingModel>> getBookingsByDriver(String driverId) {
    // Avoid composite index requirement by removing orderBy from the query.
    // We'll sort on the client by date desc.
    return _firestore
        .collection('bookings')
        .where('driverId', isEqualTo: driverId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => BookingModel.fromJson(doc.data()))
              .toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  Future<void> updateBookingStatus(
    String bookingId,
    String status, {
    String? cancelledBy,
    String? rejectionReason,
  }) async {
    try {
      // Validate status update before transaction
      final validation = await _validationService.validateBookingStatusUpdate(
        bookingId: bookingId,
        newStatus: status,
        cancelledBy: cancelledBy,
      );
      if (!validation.isValid) {
        throw Exception(validation.error ?? 'Invalid status update');
      }

      String? passengerId;
      String? passengerName;
      String? rideId;
      Map<String, dynamic>? rideData;

      await _firestore.runTransaction((txn) async {
        final bookingRef = _firestore.collection('bookings').doc(bookingId);
        final bookingSnap = await txn.get(bookingRef);
        if (!bookingSnap.exists) {
          throw Exception('Booking not found');
        }
        final booking = bookingSnap.data()!;
        final currentStatus = (booking['status'] ?? 'pending') as String;
        rideId = (booking['rideId'] ?? '') as String;
        if (rideId!.isEmpty) throw Exception('RideId missing');

        final rideRef = _firestore.collection('rides').doc(rideId);
        final rideSnap = await txn.get(rideRef);
        if (!rideSnap.exists) throw Exception('Ride not found');
        rideData = rideSnap.data()!;
        final ride = rideData!;

        final seatsBooked = (booking['seatsBooked'] ?? 1) as int;
        passengerId = (booking['passengerId'] ?? '') as String;
        passengerName = (booking['passengerName'] ?? '') as String;

        // Fetch passenger gender for privacy-preserving display
        String passengerGender = 'prefer_not_to_say';
        try {
          final userSnap = await txn.get(
            _firestore.collection('users').doc(passengerId),
          );
          if (userSnap.exists) {
            passengerGender =
                (userSnap.data()!['gender'] ?? 'prefer_not_to_say') as String;
          }
        } catch (_) {}

        List<dynamic> booked = List.from(
          (ride['booked_passengers'] as List?) ?? const [],
        );
        int availableSeats = (ride['availableSeats'] ?? 0) as int;

        Map<String, dynamic>? existing = booked
            .cast<Map<String, dynamic>?>()
            .firstWhere(
              (e) => (e?['booking_id'] ?? '') == bookingId,
              orElse: () => null,
            );

        if (status == 'confirmed' && currentStatus != 'confirmed') {
          // Check if booking is already being processed (locked)
          final isLocked = (booking['isLocked'] ?? false) as bool;
          if (isLocked) {
            throw Exception(
              'Booking is being processed by another request. Please try again in a moment.',
            );
          }

          // Additional validation: Check if ride is still active
          final rideStatus = (ride['status'] ?? 'active') as String;
          if (rideStatus != 'active') {
            throw Exception(
              'Cannot confirm booking for a ride that is no longer active',
            );
          }

          // Check if ride date is still in the future
          final rideDate = (ride['date'] as Timestamp?)?.toDate();
          if (rideDate != null && !rideDate.isAfter(DateTime.now())) {
            throw Exception(
              'Cannot confirm booking for a ride that has already passed',
            );
          }

          // Lock the booking to prevent double-booking
          txn.update(bookingRef, {
            'isLocked': true,
            'updatedAt': Timestamp.now(),
          });

          // Re-read available seats after lock to ensure accuracy
          final rideSnapAfterLock = await txn.get(rideRef);
          final rideAfterLock = rideSnapAfterLock.data()!;
          int availableSeatsAfterLock =
              (rideAfterLock['availableSeats'] ?? 0) as int;

          // Note: We can't query within a transaction, so we rely on the seat count
          // being accurate. The transaction itself ensures atomicity.
          // Additional validation happens before the transaction in validateBookingStatusUpdate

          // Concurrency guard: ensure seats are available
          if (availableSeatsAfterLock < seatsBooked) {
            // Unlock before throwing
            txn.update(bookingRef, {
              'isLocked': false,
              'updatedAt': Timestamp.now(),
            });
            throw Exception(
              'No seats available. Only $availableSeatsAfterLock seat(s) available.',
            );
          }
          availableSeats = availableSeatsAfterLock - seatsBooked;
          final entry = {
            'passenger_id': passengerId,
            'passenger_name': passengerName,
            'passenger_gender': passengerGender,
            'booking_id': bookingId,
            'booking_status': 'confirmed',
            'booked_at': Timestamp.now(),
          };
          if (existing == null) {
            booked.add(entry);
          } else {
            // Update existing to confirmed
            final idx = booked.indexWhere(
              (e) => (e as Map)['booking_id'] == bookingId,
            );
            if (idx >= 0) booked[idx] = entry;
          }

          txn.update(rideRef, {
            'availableSeats': availableSeats,
            'booked_passengers': booked,
            'updatedAt': Timestamp.now(),
          });
          txn.update(bookingRef, {
            'status': 'confirmed',
            'isLocked': false,
            'updatedAt': Timestamp.now(),
          });
        } else if (status == 'cancelled' && currentStatus == 'confirmed') {
          availableSeats += seatsBooked;
          // Mark passenger as cancelled in array
          final idx = booked.indexWhere(
            (e) => (e as Map)['booking_id'] == bookingId,
          );
          if (idx >= 0) {
            final map = Map<String, dynamic>.from(booked[idx] as Map);
            map['booking_status'] = 'cancelled';
            booked[idx] = map;
          }
          txn.update(rideRef, {
            'availableSeats': availableSeats,
            'booked_passengers': booked,
            'updatedAt': Timestamp.now(),
          });
          txn.update(bookingRef, {
            'status': 'cancelled',
            if (cancelledBy != null) 'cancelledBy': cancelledBy,
            'updatedAt': Timestamp.now(),
          });
        } else {
          // Pending->cancelled or other no-op on ride doc
          txn.update(bookingRef, {
            'status': status,
            if (status == 'cancelled' && cancelledBy != null)
              'cancelledBy': cancelledBy,
            if (status == 'cancelled' && rejectionReason != null)
              'rejectionReason': rejectionReason,
            'isLocked': false,
            'updatedAt': Timestamp.now(),
          });
        }
      });

      // Send notifications and log activities after transaction completes
      if (passengerId != null && rideId != null) {
        final driverId = rideData?['driverId'] ?? '';
        final driverName = rideData?['driverName'] ?? 'Driver';
        final seatsBooked = (rideData?['seatsBooked'] ?? 1) as int;

        if (status == 'confirmed') {
          // Log activity
          await _activityLogService.logBookingApproval(
            rideId: rideId!,
            bookingId: bookingId,
            driverId: driverId,
            driverName: driverName,
            passengerName: passengerName ?? 'Passenger',
            seatsBooked: seatsBooked,
          );

          // Notify passenger
          await _notificationService.notifyUsers(
            userIds: [passengerId!],
            title: 'Booking Confirmed!',
            body:
                'Your booking request has been accepted by ${rideData?['driverName'] ?? 'the driver'}',
            extra: {
              'type': 'booking_confirmed',
              'bookingId': bookingId,
              'rideId': rideId!,
            },
          );

          // Notify driver with updated passenger list
          if (driverId.isNotEmpty) {
            // Get updated passenger count
            final updatedRideSnap = await _firestore
                .collection('rides')
                .doc(rideId)
                .get();
            final updatedRide = updatedRideSnap.data();
            final bookedPassengers =
                (updatedRide?['booked_passengers'] as List?) ?? [];
            final confirmedCount = bookedPassengers
                .where((p) => (p as Map)['booking_status'] == 'confirmed')
                .length;

            // Note: Live location passenger list is automatically updated
            // when the position stream updates (see LiveLocationService._startPositionStream)

            await _notificationService.notifyUsers(
              userIds: [driverId],
              title: 'Passenger Added',
              body:
                  '${passengerName ?? 'A passenger'} has been added to your ride. Total passengers: $confirmedCount',
              extra: {
                'type': 'passenger_added',
                'bookingId': bookingId,
                'rideId': rideId!,
                'passengerId': passengerId!,
              },
            );
          }
        } else if (status == 'cancelled' && cancelledBy == 'driver') {
          // Log activity
          await _activityLogService.logBookingRejection(
            rideId: rideId!,
            bookingId: bookingId,
            driverId: driverId,
            driverName: driverName,
            passengerName: passengerName ?? 'Passenger',
            rejectionReason: rejectionReason,
          );

          final reasonText = rejectionReason?.isNotEmpty == true
              ? '\nReason: $rejectionReason'
              : '';
          await _notificationService.notifyUsers(
            userIds: [passengerId!],
            title: 'Booking Request Rejected',
            body:
                'Your booking request was not accepted by the driver.$reasonText',
            extra: {
              'type': 'booking_rejected',
              'bookingId': bookingId,
              'rideId': rideId!,
              'rejectionReason': rejectionReason ?? '',
            },
          );
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Get booking by passenger and rideId
  Future<BookingModel?> getBookingByPassengerAndRide(
    String passengerId,
    String rideId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('bookings')
          .where('passengerId', isEqualTo: passengerId)
          .where('rideId', isEqualTo: rideId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      return BookingModel.fromJson(querySnapshot.docs.first.data());
    } catch (e) {
      rethrow;
    }
  }

  Future<BookingModel?> getBookingById(String id) async {
    try {
      final doc = await _firestore.collection('bookings').doc(id).get();
      if (doc.exists) {
        return BookingModel.fromJson(doc.data()!);
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  Stream<List<BookingModel>> getBookingsByRide(String rideId) {
    return _firestore
        .collection('bookings')
        .where('rideId', isEqualTo: rideId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromJson(doc.data()))
              .toList(),
        );
  }

  Future<List<String>> getConfirmedPassengerIdsForRide(String rideId) async {
    final snap = await _firestore
        .collection('bookings')
        .where('rideId', isEqualTo: rideId)
        .where('status', isEqualTo: 'confirmed')
        .get();
    final ids = <String>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final id = (data['passengerId'] ?? '') as String;
      if (id.isNotEmpty) ids.add(id);
    }
    return ids;
  }

  Future<void> cancelAllForRide(String rideId) async {
    try {
      // Load ride snapshot once to compute seats and booked_passengers updates
      final rideRef = _firestore.collection('rides').doc(rideId);
      final rideSnap = await rideRef.get();
      if (!rideSnap.exists) return;
      final ride = rideSnap.data()!;

      final bookingsQuery = await _firestore
          .collection('bookings')
          .where('rideId', isEqualTo: rideId)
          .get();

      int availableSeats = (ride['availableSeats'] ?? 0) as int;
      final List<dynamic> bookedPassengers = List.from(
        (ride['booked_passengers'] as List?) ?? const [],
      );

      // Map bookingId -> seatsBooked for quick lookup
      final Map<String, int> seatsByBooking = {
        for (final doc in bookingsQuery.docs)
          doc.id: ((doc.data()['seatsBooked'] ?? 0) as num).toInt(),
      };

      // Sum seats of confirmed bookings to return them back
      int seatsToReturn = 0;
      for (final doc in bookingsQuery.docs) {
        final data = doc.data();
        final status = (data['status'] ?? 'pending') as String;
        if (status == 'confirmed') {
          seatsToReturn += ((data['seatsBooked'] ?? 0) as num).toInt();
        }
      }

      // Mark all booked_passengers entries as cancelled
      for (int i = 0; i < bookedPassengers.length; i++) {
        final entry = Map<String, dynamic>.from(bookedPassengers[i] as Map);
        entry['booking_status'] = 'cancelled';
        bookedPassengers[i] = entry;
      }

      // Prepare batch updates
      final batch = _firestore.batch();
      // Update all bookings status
      for (final doc in bookingsQuery.docs) {
        final data = doc.data();
        final status = (data['status'] ?? '') as String;
        if (status != 'cancelled') {
          batch.update(doc.reference, {
            'status': 'cancelled',
            'cancelledBy': 'driver',
            'updatedAt': Timestamp.now(),
          });
        }
      }
      // Update ride seats and booked_passengers
      batch.update(rideRef, {
        'availableSeats': availableSeats + seatsToReturn,
        'booked_passengers': bookedPassengers,
        'updatedAt': Timestamp.now(),
      });

      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }

  /// Check if cancellation is allowed based on cancellation policy and time
  bool _canCancelBooking({
    required String cancellationPolicy,
    required DateTime rideDate,
    required String rideTime,
    required String cancelledBy,
  }) {
    final now = DateTime.now();
    final timeParts = rideTime.split(':');
    final rideDateTime = DateTime(
      rideDate.year,
      rideDate.month,
      rideDate.day,
      int.tryParse(timeParts.isNotEmpty ? timeParts[0] : '0') ?? 0,
      int.tryParse(timeParts.length > 1 ? timeParts[1] : '0') ?? 0,
    );
    final hoursUntilRide = rideDateTime.difference(now).inHours;

    switch (cancellationPolicy) {
      case 'flexible':
        // Can cancel anytime before ride
        return hoursUntilRide > 0;
      case 'moderate':
        // Can cancel up to 2 hours before ride
        if (cancelledBy == 'driver') {
          return hoursUntilRide > 2;
        } else {
          return hoursUntilRide > 2;
        }
      case 'strict':
        // Can cancel up to 24 hours before ride
        return hoursUntilRide > 24;
      default:
        // Default to moderate
        return hoursUntilRide > 2;
    }
  }

  /// Cancel a confirmed booking by passenger
  Future<void> cancelBookingByPassenger(
    String bookingId, {
    String? cancellationReason,
  }) async {
    try {
      String? rideId;
      String? passengerId;
      String? passengerName;
      int? seatsBooked;
      Map<String, dynamic>? rideData;

      await _firestore.runTransaction((txn) async {
        final bookingRef = _firestore.collection('bookings').doc(bookingId);
        final bookingSnap = await txn.get(bookingRef);
        if (!bookingSnap.exists) {
          throw Exception('Booking not found');
        }
        final booking = bookingSnap.data()!;
        final currentStatus = (booking['status'] ?? 'pending') as String;

        if (currentStatus != 'confirmed') {
          throw Exception('Only confirmed bookings can be cancelled');
        }

        rideId = (booking['rideId'] ?? '') as String;
        if (rideId!.isEmpty) throw Exception('RideId missing');

        final rideRef = _firestore.collection('rides').doc(rideId);
        final rideSnap = await txn.get(rideRef);
        if (!rideSnap.exists) throw Exception('Ride not found');
        rideData = rideSnap.data()!;

        // Check cancellation policy
        final cancellationPolicy =
            (rideData!['cancellationPolicy'] ?? 'moderate') as String;
        final rideDate = (rideData!['date'] as Timestamp).toDate();
        final rideTime = (rideData!['time'] ?? '00:00') as String;

        if (!_canCancelBooking(
          cancellationPolicy: cancellationPolicy,
          rideDate: rideDate,
          rideTime: rideTime,
          cancelledBy: 'passenger',
        )) {
          throw Exception(
            'Cancellation not allowed. Please check the cancellation policy.',
          );
        }

        passengerId = (booking['passengerId'] ?? '') as String;
        passengerName = (booking['passengerName'] ?? '') as String;
        seatsBooked = (booking['seatsBooked'] ?? 1) as int;

        // Restore seats
        final currentSeats = (rideData!['availableSeats'] ?? 0) as int;
        List<dynamic> booked = List.from(
          (rideData!['booked_passengers'] as List?) ?? const [],
        );

        // Mark passenger as cancelled in array
        final idx = booked.indexWhere(
          (e) => (e as Map)['booking_id'] == bookingId,
        );
        if (idx >= 0) {
          final map = Map<String, dynamic>.from(booked[idx] as Map);
          map['booking_status'] = 'cancelled';
          booked[idx] = map;
        }

        txn.update(rideRef, {
          'availableSeats': currentSeats + (seatsBooked ?? 0),
          'booked_passengers': booked,
          'updatedAt': Timestamp.now(),
        });

        txn.update(bookingRef, {
          'status': 'cancelled',
          'cancelledBy': 'passenger',
          if (cancellationReason != null && cancellationReason.isNotEmpty)
            'rejectionReason': cancellationReason,
          'updatedAt': Timestamp.now(),
        });
      });

      // Log activity and send notifications
      if (rideId != null && passengerId != null && passengerName != null) {
        await _activityLogService.logBookingCancellationByPassenger(
          rideId: rideId!,
          bookingId: bookingId,
          passengerId: passengerId!,
          passengerName: passengerName!,
          seatsBooked: seatsBooked ?? 1,
        );

        // Notify driver
        final driverId = rideData?['driverId'] ?? '';
        if (driverId.isNotEmpty) {
          await _notificationService.notifyUsers(
            userIds: [driverId],
            title: 'Booking Cancelled',
            body:
                '$passengerName cancelled their booking. ${seatsBooked ?? 1} seat(s) are now available.',
            extra: {
              'type': 'booking_cancelled',
              'bookingId': bookingId,
              'rideId': rideId!,
              'cancelledBy': 'passenger',
            },
          );
        }

        // Notify passenger
        await _notificationService.notifyUsers(
          userIds: [passengerId!],
          title: 'Booking Cancelled',
          body: 'Your booking has been cancelled successfully.',
          extra: {
            'type': 'booking_cancelled',
            'bookingId': bookingId,
            'rideId': rideId!,
          },
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Cancel a confirmed booking by driver
  Future<void> cancelBookingByDriver(
    String bookingId, {
    String? cancellationReason,
  }) async {
    try {
      String? rideId;
      String? driverId;
      String? driverName;
      String? passengerId;
      String? passengerName;
      int? seatsBooked;
      Map<String, dynamic>? rideData;

      await _firestore.runTransaction((txn) async {
        final bookingRef = _firestore.collection('bookings').doc(bookingId);
        final bookingSnap = await txn.get(bookingRef);
        if (!bookingSnap.exists) {
          throw Exception('Booking not found');
        }
        final booking = bookingSnap.data()!;
        final currentStatus = (booking['status'] ?? 'pending') as String;

        if (currentStatus != 'confirmed') {
          throw Exception('Only confirmed bookings can be cancelled');
        }

        rideId = (booking['rideId'] ?? '') as String;
        if (rideId!.isEmpty) throw Exception('RideId missing');

        final rideRef = _firestore.collection('rides').doc(rideId);
        final rideSnap = await txn.get(rideRef);
        if (!rideSnap.exists) throw Exception('Ride not found');
        rideData = rideSnap.data()!;

        // Check cancellation policy
        final cancellationPolicy =
            (rideData!['cancellationPolicy'] ?? 'moderate') as String;
        final rideDate = (rideData!['date'] as Timestamp).toDate();
        final rideTime = (rideData!['time'] ?? '00:00') as String;

        if (!_canCancelBooking(
          cancellationPolicy: cancellationPolicy,
          rideDate: rideDate,
          rideTime: rideTime,
          cancelledBy: 'driver',
        )) {
          throw Exception(
            'Cancellation not allowed. Please check the cancellation policy.',
          );
        }

        driverId = (rideData!['driverId'] ?? '') as String;
        driverName = (rideData!['driverName'] ?? '') as String;
        passengerId = (booking['passengerId'] ?? '') as String;
        passengerName = (booking['passengerName'] ?? '') as String;
        seatsBooked = (booking['seatsBooked'] ?? 1) as int;

        // Restore seats
        final currentSeats = (rideData!['availableSeats'] ?? 0) as int;
        List<dynamic> booked = List.from(
          (rideData!['booked_passengers'] as List?) ?? const [],
        );

        // Mark passenger as cancelled in array
        final idx = booked.indexWhere(
          (e) => (e as Map)['booking_id'] == bookingId,
        );
        if (idx >= 0) {
          final map = Map<String, dynamic>.from(booked[idx] as Map);
          map['booking_status'] = 'cancelled';
          booked[idx] = map;
        }

        txn.update(rideRef, {
          'availableSeats': currentSeats + (seatsBooked ?? 0),
          'booked_passengers': booked,
          'updatedAt': Timestamp.now(),
        });

        txn.update(bookingRef, {
          'status': 'cancelled',
          'cancelledBy': 'driver',
          if (cancellationReason != null && cancellationReason.isNotEmpty)
            'rejectionReason': cancellationReason,
          'updatedAt': Timestamp.now(),
        });
      });

      // Log activity and send notifications
      if (rideId != null &&
          driverId != null &&
          driverName != null &&
          passengerId != null &&
          passengerName != null) {
        await _activityLogService.logBookingCancellationByDriver(
          rideId: rideId!,
          bookingId: bookingId,
          driverId: driverId!,
          driverName: driverName!,
          passengerName: passengerName!,
          seatsBooked: seatsBooked ?? 1,
          cancellationReason: cancellationReason,
        );

        // Notify passenger
        final reasonText = cancellationReason?.isNotEmpty == true
            ? '\nReason: $cancellationReason'
            : '';
        await _notificationService.notifyUsers(
          userIds: [passengerId!],
          title: 'Booking Cancelled by Driver',
          body: 'Your booking has been cancelled by the driver.$reasonText',
          extra: {
            'type': 'booking_cancelled',
            'bookingId': bookingId,
            'rideId': rideId!,
            'cancelledBy': 'driver',
            'cancellationReason': cancellationReason ?? '',
          },
        );

        // Notify driver
        await _notificationService.notifyUsers(
          userIds: [driverId!],
          title: 'Booking Cancelled',
          body:
              'You have cancelled $passengerName\'s booking. ${seatsBooked ?? 1} seat(s) are now available.',
          extra: {
            'type': 'booking_cancelled',
            'bookingId': bookingId,
            'rideId': rideId!,
          },
        );
      }
    } catch (e) {
      rethrow;
    }
  }
}
