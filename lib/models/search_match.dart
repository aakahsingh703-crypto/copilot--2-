import 'package:copilot/models/ride_model.dart';

enum MatchType { direct, passThrough }

class SearchMatch {
  final RideModel ride;
  final MatchType type;
  final double passengerFarePerSeat; // Computed for the passenger's segment
  final double passengerDistanceKm; // Distance of the passenger's segment
  final String? label; // e.g., "Route Match" for pass-through

  // Context for UI clarity
  final String passengerFromName; // e.g., Gurugram
  final String passengerToName; // e.g., Lucknow
  final double? fromProximityMeters; // Distance from passenger pickup to route
  final double? toProximityMeters; // Distance from passenger drop to route

  const SearchMatch({
    required this.ride,
    required this.type,
    required this.passengerFarePerSeat,
    required this.passengerDistanceKm,
    required this.passengerFromName,
    required this.passengerToName,
    this.fromProximityMeters,
    this.toProximityMeters,
    this.label,
  });
}
