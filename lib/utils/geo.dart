import 'dart:math' as math;
import 'package:copilot/utils/pricing.dart';

class GeoCoord {
  final double lat;
  final double lng;
  const GeoCoord(this.lat, this.lng);
}

// Polyline decoder (Google Encoded Polyline Algorithm Format)
List<GeoCoord> decodePolyline(String polyline) {
  if (polyline.isEmpty) return const [];
  final List<GeoCoord> points = [];
  int index = 0;
  int lat = 0;
  int lng = 0;

  while (index < polyline.length) {
    int b;
    int shift = 0;
    int result = 0;
    do {
      b = polyline.codeUnitAt(index++) - 63;
      result |= (b & 0x1F) << shift;
      shift += 5;
    } while (b >= 0x20);
    final dlat = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
    lat += dlat;

    shift = 0;
    result = 0;
    do {
      b = polyline.codeUnitAt(index++) - 63;
      result |= (b & 0x1F) << shift;
      shift += 5;
    } while (b >= 0x20);
    final dlng = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
    lng += dlng;

    points.add(GeoCoord(lat / 1e5, lng / 1e5));
  }

  return points;
}

double _toRad(double deg) => deg * math.pi / 180.0;
double _toDeg(double rad) => rad * 180.0 / math.pi;

double distanceMeters(GeoCoord a, GeoCoord b) =>
    haversineKm(lat1: a.lat, lon1: a.lng, lat2: b.lat, lon2: b.lng) * 1000.0;

double _initialBearingRad(GeoCoord a, GeoCoord b) {
  final phi1 = _toRad(a.lat);
  final phi2 = _toRad(b.lat);
  final dLon = _toRad(b.lng - a.lng);
  final y = math.sin(dLon) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(dLon);
  return math.atan2(y, x);
}

// Cross-track distance of point c from great-circle path a->b. Returns meters.
double _crossTrackDistanceMeters(GeoCoord c, GeoCoord a, GeoCoord b) {
  const R = 6371000.0; // meters
  final d13 = distanceMeters(a, c);
  if (d13 == 0) return 0.0;
  final theta13 = _initialBearingRad(a, c);
  final theta12 = _initialBearingRad(a, b);
  final xt = math.asin(math.sin(d13 / R) * math.sin(theta13 - theta12)) * R;
  return xt.abs();
}

// Along-track distance from a to the closest point to c on a->b. Returns meters.
double _alongTrackDistanceMeters(GeoCoord c, GeoCoord a, GeoCoord b) {
  const R = 6371000.0; // meters
  final d13 = distanceMeters(a, c);
  if (d13 == 0) return 0.0;
  final xt = _crossTrackDistanceMeters(c, a, b);
  final at = math.acos(math.min(1.0, math.max(-1.0, math.cos(d13 / R) / math.cos(xt / R)))) * R;
  return at;
}

// Minimum distance from a point to a path defined by polyline points. Returns meters and nearest segment index.
({double meters, int segmentIndex, double t}) minDistanceToPath(GeoCoord p, List<GeoCoord> path) {
  if (path.length < 2) {
    if (path.isEmpty) return (meters: double.infinity, segmentIndex: -1, t: 0.0);
    return (meters: distanceMeters(p, path.first), segmentIndex: 0, t: 0.0);
  }
  double best = double.infinity;
  int bestIdx = 0;
  double bestT = 0.0;
  for (int i = 0; i < path.length - 1; i++) {
    final a = path[i];
    final b = path[i + 1];
    final at = _alongTrackDistanceMeters(p, a, b);
    final abLen = distanceMeters(a, b);
    double meters;
    double t;
    if (at < 0) {
      meters = distanceMeters(p, a);
      t = 0.0;
    } else if (at > abLen) {
      meters = distanceMeters(p, b);
      t = 1.0;
    } else {
      meters = _crossTrackDistanceMeters(p, a, b);
      t = at / abLen;
    }
    if (meters < best) {
      best = meters;
      bestIdx = i;
      bestT = t;
    }
  }
  return (meters: best, segmentIndex: bestIdx, t: bestT);
}

// Sum of path distance between indices (inclusive start, exclusive end). Returns km.
double pathDistanceKm(List<GeoCoord> path, int startIndex, int endIndex) {
  if (path.isEmpty) return 0.0;
  if (startIndex < 0) startIndex = 0;
  if (endIndex > path.length - 1) endIndex = path.length - 1;
  if (endIndex <= startIndex) return 0.0;
  double meters = 0.0;
  for (int i = startIndex; i < endIndex; i++) {
    meters += distanceMeters(path[i], path[i + 1]);
  }
  return meters / 1000.0;
}

double _segmentLengthMeters(List<GeoCoord> path, int index) {
  if (index < 0 || index >= path.length - 1) return 0.0;
  return distanceMeters(path[index], path[index + 1]);
}

// Distance along path between two positions defined by (segmentIndex, t) pairs. t in [0,1]. Returns km.
double pathDistanceBetweenPositionsKm(
  List<GeoCoord> path, {
  required int indexA,
  required double tA,
  required int indexB,
  required double tB,
}) {
  if (path.length < 2) return 0.0;
  // Normalize order
  bool inverted = false;
  int a = indexA;
  int b = indexB;
  double ta = tA;
  double tb = tB;
  if (b < a || (a == b && tb < ta)) {
    inverted = true;
    a = indexB;
    b = indexA;
    ta = tB;
    tb = tA;
  }

  if (a == b) {
    final segLen = _segmentLengthMeters(path, a);
    return ((tb - ta).abs() * segLen) / 1000.0;
  }

  double meters = 0.0;
  // Remaining part of segment a
  meters += (1.0 - ta) * _segmentLengthMeters(path, a);
  // Full middle segments
  for (int i = a + 1; i < b; i++) {
    meters += _segmentLengthMeters(path, i);
  }
  // Part of last segment b
  meters += tb * _segmentLengthMeters(path, b);
  return meters / 1000.0;
}
