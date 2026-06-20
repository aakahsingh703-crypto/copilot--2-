import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/ride_service.dart';
import 'package:copilot/models/ride_model.dart';
import 'package:copilot/models/search_match.dart';

final rideServiceProvider = Provider<RideService>((ref) => RideService());

final allRidesProvider = StreamProvider<List<RideModel>>((ref) {
  return ref.watch(rideServiceProvider).getRides();
});

final driverRidesProvider = StreamProvider.family<List<RideModel>, String>((
  ref,
  driverId,
) {
  return ref.watch(rideServiceProvider).getDriverRides(driverId);
});

final searchRidesProvider =
    StreamProvider.family<List<RideModel>, SearchParams>((ref, params) {
      return ref
          .watch(rideServiceProvider)
          .searchRides(
            params.from,
            params.to,
            params.date,
            petFriendly: params.petFriendly,
            ambience: params.ambience,
          );
    });

final rideByIdProvider = FutureProvider.family<RideModel?, String>((
  ref,
  rideId,
) async {
  return await ref.watch(rideServiceProvider).getRideById(rideId);
});

final rideStreamByIdProvider = StreamProvider.family<RideModel?, String>((
  ref,
  rideId,
) {
  return ref.watch(rideServiceProvider).getRideStreamById(rideId);
});

class SearchParams {
  final String from;
  final String to;
  final DateTime date;
  // Optional comfort filters
  final bool? petFriendly;
  final String? ambience; // 'music' | 'silent'

  SearchParams({
    required this.from,
    required this.to,
    required this.date,
    this.petFriendly,
    this.ambience,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchParams &&
          runtimeType == other.runtimeType &&
          from == other.from &&
          to == other.to &&
          date == other.date &&
          petFriendly == other.petFriendly &&
          ambience == other.ambience;

  @override
  int get hashCode =>
      from.hashCode ^
      to.hashCode ^
      date.hashCode ^
      (petFriendly?.hashCode ?? 0) ^
      (ambience?.hashCode ?? 0);
}

class SmartSearchParams {
  final double fromLat;
  final double fromLng;
  final double toLat;
  final double toLng;
  final String fromName;
  final String toName;
  final DateTime date;
  final double proximityKm;
  // Optional comfort filters
  final bool? petFriendly;
  final String? ambience; // 'music' | 'silent'

  const SmartSearchParams({
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
    required this.fromName,
    required this.toName,
    required this.date,
    this.proximityKm = 10.0,
    this.petFriendly,
    this.ambience,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SmartSearchParams &&
          runtimeType == other.runtimeType &&
          fromLat == other.fromLat &&
          fromLng == other.fromLng &&
          toLat == other.toLat &&
          toLng == other.toLng &&
          fromName == other.fromName &&
          toName == other.toName &&
          date == other.date &&
          proximityKm == other.proximityKm &&
          petFriendly == other.petFriendly &&
          ambience == other.ambience;

  @override
  int get hashCode =>
      fromLat.hashCode ^
      fromLng.hashCode ^
      toLat.hashCode ^
      toLng.hashCode ^
      fromName.hashCode ^
      toName.hashCode ^
      date.hashCode ^
      proximityKm.hashCode ^
      (petFriendly?.hashCode ?? 0) ^
      (ambience?.hashCode ?? 0);
}

final smartSearchRidesProvider =
    StreamProvider.family<List<SearchMatch>, SmartSearchParams>((ref, params) {
      return ref
          .watch(rideServiceProvider)
          .searchRidesSmart(
            fromLat: params.fromLat,
            fromLng: params.fromLng,
            toLat: params.toLat,
            toLng: params.toLng,
            fromName: params.fromName,
            toName: params.toName,
            date: params.date,
            proximityKm: params.proximityKm,
            petFriendly: params.petFriendly,
            ambience: params.ambience,
          );
    });

final driverPastTripsProvider = StreamProvider.family<List<RideModel>, String>((
  ref,
  driverId,
) {
  return ref.watch(rideServiceProvider).getDriverPastTrips(driverId);
});

final passengerPastTripsProvider =
    StreamProvider.family<List<RideModel>, String>((ref, passengerId) {
      return ref.watch(rideServiceProvider).getPassengerPastTrips(passengerId);
    });
