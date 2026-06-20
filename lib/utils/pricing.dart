import 'dart:math' as math;

// Pricing constants
// Base policy: maximum allowed rate per km
// Recommended fare = distance (km) * 2.5 rupees, which becomes the maximum price per seat
const double kMaxRatePerKm = 2.5; // ₹2.5 per km

// Suggested rate policy: same as max (recommended price = distance * 2.5)
const double kSuggestedRatePerKm = 2.5; // ₹2.5 per km

double _toRadians(double degree) => degree * (math.pi / 180.0);

// Returns great-circle distance in kilometers using the Haversine formula
double haversineKm({
  required double lat1,
  required double lon1,
  required double lat2,
  required double lon2,
}) {
  if ([lat1, lon1, lat2, lon2].any((v) => v.isNaN)) return 0.0;
  if ((lat1 == 0 && lon1 == 0) || (lat2 == 0 && lon2 == 0)) return 0.0;
  const earthRadiusKm = 6371.0;
  final dLat = _toRadians(lat2 - lat1);
  final dLon = _toRadians(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_toRadians(lat1)) *
          math.cos(_toRadians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

double computeMaxPricePerSeat({
  required double distanceKm,
  required int seats,
}) {
  if (distanceKm <= 0 || seats <= 0) return 0.0;
  return (distanceKm * kMaxRatePerKm) / seats;
}

double computeSuggestedPricePerSeat({
  required double distanceKm,
  required int seats,
}) {
  if (distanceKm <= 0 || seats <= 0) return 0.0;
  return (distanceKm * kSuggestedRatePerKm) / seats;
}

String formatInr(num value) => '₹${value.toStringAsFixed(0)}';
