import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/models/live_location_model.dart';
import 'package:copilot/services/live_location_service.dart';

final liveLocationStreamProvider =
    StreamProvider.family<LiveLocationModel?, String>((ref, rideId) {
      final svc = ref.read(liveLocationServiceProvider);
      return svc.watchForRide(rideId);
    });

final liveLocationControllerProvider = Provider<LiveLocationController>((ref) {
  final svc = ref.read(liveLocationServiceProvider);
  return LiveLocationController(svc);
});

class LiveLocationController {
  final LiveLocationService _service;
  LiveLocationController(this._service);

  /// Start sharing location. If passengerIds is null, it will automatically fetch confirmed passengers.
  Future<void> start(String rideId, {List<String>? passengerIds}) =>
      _service.startSharing(rideId: rideId, passengerIds: passengerIds);

  Future<void> stop(String rideId) => _service.stopSharing(rideId: rideId);

  /// Update passenger list for active sharing session
  Future<void> updatePassengerList(String rideId) =>
      _service.updatePassengerList(rideId: rideId);
}
