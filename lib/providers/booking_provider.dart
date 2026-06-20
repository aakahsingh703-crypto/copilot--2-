import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/booking_service.dart';
import 'package:copilot/models/booking_model.dart';

final bookingServiceProvider = Provider<BookingService>((ref) => BookingService());

final passengerBookingsProvider = StreamProvider.family<List<BookingModel>, String>((ref, passengerId) {
  return ref.watch(bookingServiceProvider).getBookingsByPassenger(passengerId);
});

final driverBookingsProvider = StreamProvider.family<List<BookingModel>, String>((ref, driverId) {
  return ref.watch(bookingServiceProvider).getBookingsByDriver(driverId);
});

final rideBookingsProvider = StreamProvider.family<List<BookingModel>, String>((ref, rideId) {
  return ref.watch(bookingServiceProvider).getBookingsByRide(rideId);
});

final bookingByIdProvider = FutureProvider.family<BookingModel?, String>((ref, bookingId) async {
  return await ref.watch(bookingServiceProvider).getBookingById(bookingId);
});
