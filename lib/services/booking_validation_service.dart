import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/booking_model.dart';
import 'package:copilot/models/ride_model.dart';

/// Service to validate booking operations and handle edge cases
class BookingValidationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Validate booking request before creation
  Future<ValidationResult> validateBookingRequest({
    required BookingModel booking,
  }) async {
    try {
      // 1. Check if ride exists
      final rideDoc = await _firestore
          .collection('rides')
          .doc(booking.rideId)
          .get();
      if (!rideDoc.exists) {
        return ValidationResult(isValid: false, error: 'Ride not found');
      }

      final rideData = rideDoc.data()!;
      final ride = RideModel.fromJson(rideData);

      // 2. Check if ride is active
      if (ride.status != 'active' || ride.isDraft) {
        return ValidationResult(
          isValid: false,
          error: 'Ride is not available for booking',
        );
      }

      // 3. Check if ride date and time is in the future
      final now = DateTime.now();
      // Parse ride time to create full DateTime
      final rideDateTime = _parseRideDateTime(ride.date, ride.time);
      if (rideDateTime == null || !rideDateTime.isAfter(now)) {
        return ValidationResult(
          isValid: false,
          error: 'Cannot book a ride that has already passed',
        );
      }

      // Additional check: Don't allow booking rides less than 30 minutes in the future
      final thirtyMinutesFromNow = now.add(const Duration(minutes: 30));
      if (rideDateTime.isBefore(thirtyMinutesFromNow)) {
        return ValidationResult(
          isValid: false,
          error: 'Cannot book a ride that starts in less than 30 minutes',
        );
      }

      // 4. Validate seat count
      if (booking.seatsBooked <= 0) {
        return ValidationResult(
          isValid: false,
          error: 'Must book at least 1 seat',
        );
      }

      if (booking.seatsBooked > ride.availableSeats) {
        return ValidationResult(
          isValid: false,
          error:
              'Not enough seats available. Only ${ride.availableSeats} seat(s) remaining',
        );
      }

      // 5. Check if passenger already has a booking for this ride
      final existingBookings = await _firestore
          .collection('bookings')
          .where('rideId', isEqualTo: booking.rideId)
          .where('passengerId', isEqualTo: booking.passengerId)
          .where('status', whereIn: ['pending', 'confirmed'])
          .get();

      if (existingBookings.docs.isNotEmpty) {
        return ValidationResult(
          isValid: false,
          error: 'You already have a booking for this ride',
        );
      }

      // 6. Check if passenger is the driver
      if (booking.passengerId == booking.driverId) {
        return ValidationResult(
          isValid: false,
          error: 'Driver cannot book their own ride',
        );
      }

      // 7. Validate price
      if (booking.totalPrice <= 0) {
        return ValidationResult(isValid: false, error: 'Invalid booking price');
      }

      return ValidationResult(isValid: true);
    } catch (e) {
      return ValidationResult(
        isValid: false,
        error: 'Validation error: ${e.toString()}',
      );
    }
  }

  /// Validate booking status update
  Future<ValidationResult> validateBookingStatusUpdate({
    required String bookingId,
    required String newStatus,
    required String? cancelledBy,
  }) async {
    try {
      final bookingDoc = await _firestore
          .collection('bookings')
          .doc(bookingId)
          .get();
      if (!bookingDoc.exists) {
        return ValidationResult(isValid: false, error: 'Booking not found');
      }

      final bookingData = bookingDoc.data()!;
      final currentStatus = bookingData['status'] as String? ?? '';

      // Validate status transition
      if (newStatus == 'confirmed' && currentStatus != 'pending') {
        return ValidationResult(
          isValid: false,
          error: 'Can only confirm pending bookings',
        );
      }

      // Note: 'rejected' status is not used - drivers cancel bookings instead
      // This check is kept for backward compatibility but should not be reached
      if (newStatus == 'rejected') {
        return ValidationResult(
          isValid: false,
          error: 'Rejection is not supported. Use cancellation instead.',
        );
      }

      if (newStatus == 'cancelled') {
        if (currentStatus == 'cancelled') {
          return ValidationResult(
            isValid: false,
            error: 'Booking is already cancelled',
          );
        }
        if (cancelledBy == null) {
          return ValidationResult(
            isValid: false,
            error: 'Cancellation must specify who cancelled',
          );
        }
      }

      // Check if booking is locked (being processed)
      final isLocked = bookingData['isLocked'] as bool? ?? false;
      if (isLocked && newStatus != currentStatus) {
        return ValidationResult(
          isValid: false,
          error: 'Booking is currently being processed. Please try again.',
        );
      }

      return ValidationResult(isValid: true);
    } catch (e) {
      return ValidationResult(
        isValid: false,
        error: 'Validation error: ${e.toString()}',
      );
    }
  }

  /// Validate seat availability with concurrency check
  Future<SeatAvailabilityResult> checkSeatAvailability({
    required String rideId,
    required int requestedSeats,
  }) async {
    try {
      final rideDoc = await _firestore.collection('rides').doc(rideId).get();
      if (!rideDoc.exists) {
        return SeatAvailabilityResult(
          isAvailable: false,
          availableSeats: 0,
          error: 'Ride not found',
        );
      }

      final rideData = rideDoc.data()!;
      final availableSeats = (rideData['availableSeats'] ?? 0) as int;

      // Count locked seats from pending bookings
      final pendingBookings = await _firestore
          .collection('bookings')
          .where('rideId', isEqualTo: rideId)
          .where('status', isEqualTo: 'pending')
          .where('isLocked', isEqualTo: true)
          .get();

      int lockedSeats = 0;
      for (final booking in pendingBookings.docs) {
        final seats = (booking.data()['seatsBooked'] ?? 0) as int;
        lockedSeats += seats;
      }

      final actuallyAvailable = availableSeats - lockedSeats;

      if (requestedSeats > actuallyAvailable) {
        return SeatAvailabilityResult(
          isAvailable: false,
          availableSeats: actuallyAvailable,
          error:
              'Not enough seats available. Only $actuallyAvailable seat(s) available after accounting for pending bookings.',
        );
      }

      return SeatAvailabilityResult(
        isAvailable: true,
        availableSeats: actuallyAvailable,
      );
    } catch (e) {
      return SeatAvailabilityResult(
        isAvailable: false,
        availableSeats: 0,
        error: 'Error checking seat availability: ${e.toString()}',
      );
    }
  }

  /// Parse ride date and time into DateTime
  DateTime? _parseRideDateTime(DateTime date, String time) {
    try {
      // Parse time string (format: "HH:MM AM/PM" or "HH:MM")
      final timeParts = time
          .replaceAll(RegExp(r'[AaPp][Mm]'), '')
          .trim()
          .split(':');
      if (timeParts.length < 2) return null;

      int hour = int.parse(timeParts[0]);
      int minute = int.parse(timeParts[1].split(' ').first);

      // Handle AM/PM
      if (time.toUpperCase().contains('PM') && hour != 12) {
        hour += 12;
      } else if (time.toUpperCase().contains('AM') && hour == 12) {
        hour = 0;
      }

      return DateTime(date.year, date.month, date.day, hour, minute);
    } catch (e) {
      // If parsing fails, just use the date
      return date;
    }
  }
}

class ValidationResult {
  final bool isValid;
  final String? error;

  ValidationResult({required this.isValid, this.error});
}

class SeatAvailabilityResult {
  final bool isAvailable;
  final int availableSeats;
  final String? error;

  SeatAvailabilityResult({
    required this.isAvailable,
    required this.availableSeats,
    this.error,
  });
}
