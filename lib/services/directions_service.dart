import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:copilot/config.dart';
import 'package:copilot/utils/pricing.dart';

class DirectionsResult {
  final String polyline;
  final double distanceKm;
  final int durationSeconds; // Duration in seconds from Google Maps API
  const DirectionsResult({
    required this.polyline,
    required this.distanceKm,
    this.durationSeconds = 0,
  });
}

/// Represents a route option with details
class RouteOption {
  final String polyline;
  final double distanceKm;
  final int durationSeconds;
  final String summary; // Route summary (e.g., "via NH-30")
  final List<String> warnings; // Route warnings (e.g., "Tolls")
  final int routeIndex; // Index of route in Google Maps response

  const RouteOption({
    required this.polyline,
    required this.distanceKm,
    required this.durationSeconds,
    required this.summary,
    this.warnings = const [],
    required this.routeIndex,
  });

  String get formattedDuration {
    final hours = durationSeconds ~/ 3600;
    final minutes = (durationSeconds % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  String get formattedDistance {
    if (distanceKm >= 1) {
      return '${distanceKm.toStringAsFixed(1)} km';
    }
    return '${(distanceKm * 1000).toStringAsFixed(0)} m';
  }
}

class DirectionsService {
  static const _baseUrl =
      'https://maps.googleapis.com/maps/api/directions/json';

  Future<DirectionsResult> fetchRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) async {
    final key = AppConfig.googleMapsApiKey;
    if (key.isEmpty) {
      // Fallback to straight-line distance; no polyline available
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: dKm,
        durationSeconds: 0,
      );
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'origin': '$fromLat,$fromLng',
        'destination': '$toLat,$toLng',
        'mode': 'driving',
        'key': key,
      },
    );

    final resp = await http.get(uri);
    if (resp.statusCode != 200) {
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: dKm,
        durationSeconds: 0,
      );
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final status = data['status']?.toString() ?? 'UNKNOWN';
    if (status != 'OK') {
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: dKm,
        durationSeconds: 0,
      );
    }

    final routes = (data['routes'] as List?) ?? [];
    if (routes.isEmpty) {
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: dKm,
        durationSeconds: 0,
      );
    }

    final route = routes.first as Map<String, dynamic>;
    final overviewPolyline =
        (route['overview_polyline'] as Map?)?['points']?.toString() ?? '';
    // Sum legs distance and duration
    double meters = 0.0;
    int totalSeconds = 0;
    final legs = (route['legs'] as List?) ?? [];
    for (final leg in legs) {
      final dist = (leg as Map)['distance'] as Map?;
      final value = (dist?['value'] ?? 0).toDouble();
      meters += value;

      final duration = (leg as Map)['duration'] as Map?;
      final durationValue = (duration?['value'] ?? 0) as int;
      totalSeconds += durationValue;
    }
    final km = meters / 1000.0;
    return DirectionsResult(
      polyline: overviewPolyline,
      distanceKm: km,
      durationSeconds: totalSeconds,
    );
  }

  /// Fetch route with multiple waypoints (intermediate stops)
  /// Returns total distance and combined polyline
  Future<DirectionsResult> fetchMultiStopRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    required List<({double lat, double lng})> waypoints,
  }) async {
    final key = AppConfig.googleMapsApiKey;

    // If no waypoints, use simple route
    if (waypoints.isEmpty) {
      return fetchRoute(
        fromLat: fromLat,
        fromLng: fromLng,
        toLat: toLat,
        toLng: toLng,
      );
    }

    if (key.isEmpty) {
      // Fallback: calculate straight-line distances
      double totalKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: waypoints.first.lat,
        lon2: waypoints.first.lng,
      );
      for (int i = 0; i < waypoints.length - 1; i++) {
        totalKm += haversineKm(
          lat1: waypoints[i].lat,
          lon1: waypoints[i].lng,
          lat2: waypoints[i + 1].lat,
          lon2: waypoints[i + 1].lng,
        );
      }
      totalKm += haversineKm(
        lat1: waypoints.last.lat,
        lon1: waypoints.last.lng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: totalKm,
        durationSeconds: 0,
      );
    }

    // Build waypoints string
    final waypointsStr = waypoints.map((wp) => '${wp.lat},${wp.lng}').join('|');

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'origin': '$fromLat,$fromLng',
        'destination': '$toLat,$toLng',
        'waypoints': waypointsStr,
        'mode': 'driving',
        'key': key,
      },
    );

    final resp = await http.get(uri);
    if (resp.statusCode != 200) {
      // Fallback to haversine
      double totalKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: waypoints.first.lat,
        lon2: waypoints.first.lng,
      );
      for (int i = 0; i < waypoints.length - 1; i++) {
        totalKm += haversineKm(
          lat1: waypoints[i].lat,
          lon1: waypoints[i].lng,
          lat2: waypoints[i + 1].lat,
          lon2: waypoints[i + 1].lng,
        );
      }
      totalKm += haversineKm(
        lat1: waypoints.last.lat,
        lon1: waypoints.last.lng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: totalKm,
        durationSeconds: 0,
      );
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final status = data['status']?.toString() ?? 'UNKNOWN';
    if (status != 'OK') {
      // Fallback to haversine
      double totalKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: waypoints.first.lat,
        lon2: waypoints.first.lng,
      );
      for (int i = 0; i < waypoints.length - 1; i++) {
        totalKm += haversineKm(
          lat1: waypoints[i].lat,
          lon1: waypoints[i].lng,
          lat2: waypoints[i + 1].lat,
          lon2: waypoints[i + 1].lng,
        );
      }
      totalKm += haversineKm(
        lat1: waypoints.last.lat,
        lon1: waypoints.last.lng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: totalKm,
        durationSeconds: 0,
      );
    }

    final routes = (data['routes'] as List?) ?? [];
    if (routes.isEmpty) {
      // Fallback to haversine
      double totalKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: waypoints.first.lat,
        lon2: waypoints.first.lng,
      );
      for (int i = 0; i < waypoints.length - 1; i++) {
        totalKm += haversineKm(
          lat1: waypoints[i].lat,
          lon1: waypoints[i].lng,
          lat2: waypoints[i + 1].lat,
          lon2: waypoints[i + 1].lng,
        );
      }
      totalKm += haversineKm(
        lat1: waypoints.last.lat,
        lon1: waypoints.last.lng,
        lat2: toLat,
        lon2: toLng,
      );
      return DirectionsResult(
        polyline: '',
        distanceKm: totalKm,
        durationSeconds: 0,
      );
    }

    final route = routes.first as Map<String, dynamic>;
    final overviewPolyline =
        (route['overview_polyline'] as Map?)?['points']?.toString() ?? '';

    // Sum all legs distance and duration
    double meters = 0.0;
    int totalSeconds = 0;
    final legs = (route['legs'] as List?) ?? [];
    for (final leg in legs) {
      final dist = (leg as Map)['distance'] as Map?;
      final value = (dist?['value'] ?? 0).toDouble();
      meters += value;

      final duration = (leg as Map)['duration'] as Map?;
      final durationValue = (duration?['value'] ?? 0) as int;
      totalSeconds += durationValue;
    }
    final km = meters / 1000.0;
    return DirectionsResult(
      polyline: overviewPolyline,
      distanceKm: km,
      durationSeconds: totalSeconds,
    );
  }

  /// Calculate segment distances for multi-stop route
  /// Returns list of distances for each segment
  Future<List<double>> calculateSegmentDistances({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    required List<({double lat, double lng})> waypoints,
  }) async {
    final List<double> segmentDistances = [];

    // Calculate distance from source to first stop
    if (waypoints.isNotEmpty) {
      final firstSegment = await fetchRoute(
        fromLat: fromLat,
        fromLng: fromLng,
        toLat: waypoints.first.lat,
        toLng: waypoints.first.lng,
      );
      segmentDistances.add(firstSegment.distanceKm);

      // Calculate distances between intermediate stops
      for (int i = 0; i < waypoints.length - 1; i++) {
        final segment = await fetchRoute(
          fromLat: waypoints[i].lat,
          fromLng: waypoints[i].lng,
          toLat: waypoints[i + 1].lat,
          toLng: waypoints[i + 1].lng,
        );
        segmentDistances.add(segment.distanceKm);
      }

      // Calculate distance from last stop to destination
      final lastSegment = await fetchRoute(
        fromLat: waypoints.last.lat,
        fromLng: waypoints.last.lng,
        toLat: toLat,
        toLng: toLng,
      );
      segmentDistances.add(lastSegment.distanceKm);
    } else {
      // No waypoints, just source to destination
      final segment = await fetchRoute(
        fromLat: fromLat,
        fromLng: fromLng,
        toLat: toLat,
        toLng: toLng,
      );
      segmentDistances.add(segment.distanceKm);
    }

    return segmentDistances;
  }

  /// Fetch multiple route alternatives (like Google Maps and BlaBlaCar)
  /// Returns list of route options sorted by duration
  Future<List<RouteOption>> fetchMultipleRoutes({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    List<({double lat, double lng})>? waypoints,
    int maxAlternatives = 3,
  }) async {
    final key = AppConfig.googleMapsApiKey;
    if (key.isEmpty) {
      // Fallback: return single route with haversine distance
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return [
        RouteOption(
          polyline: '',
          distanceKm: dKm,
          durationSeconds: 0,
          summary: 'Direct route',
          routeIndex: 0,
        ),
      ];
    }

    // Build waypoints string if provided
    String? waypointsStr;
    if (waypoints != null && waypoints.isNotEmpty) {
      waypointsStr = waypoints.map((wp) => '${wp.lat},${wp.lng}').join('|');
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'origin': '$fromLat,$fromLng',
        'destination': '$toLat,$toLng',
        if (waypointsStr != null) 'waypoints': waypointsStr,
        'mode': 'driving',
        'alternatives': 'true', // Request alternative routes
        'key': key,
      },
    );

    final resp = await http.get(uri);
    if (resp.statusCode != 200) {
      // Fallback
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return [
        RouteOption(
          polyline: '',
          distanceKm: dKm,
          durationSeconds: 0,
          summary: 'Direct route',
          routeIndex: 0,
        ),
      ];
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final status = data['status']?.toString() ?? 'UNKNOWN';
    if (status != 'OK') {
      // Fallback
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return [
        RouteOption(
          polyline: '',
          distanceKm: dKm,
          durationSeconds: 0,
          summary: 'Direct route',
          routeIndex: 0,
        ),
      ];
    }

    final routes = (data['routes'] as List?) ?? [];
    if (routes.isEmpty) {
      // Fallback
      final dKm = haversineKm(
        lat1: fromLat,
        lon1: fromLng,
        lat2: toLat,
        lon2: toLng,
      );
      return [
        RouteOption(
          polyline: '',
          distanceKm: dKm,
          durationSeconds: 0,
          summary: 'Direct route',
          routeIndex: 0,
        ),
      ];
    }

    // Process all routes (up to maxAlternatives)
    final List<RouteOption> routeOptions = [];
    for (int i = 0; i < routes.length && i < maxAlternatives; i++) {
      final route = routes[i] as Map<String, dynamic>;
      final overviewPolyline =
          (route['overview_polyline'] as Map?)?['points']?.toString() ?? '';

      // Extract summary (route name/summary)
      String summary = 'Route ${i + 1}';
      final routeSummary = route['summary']?.toString() ?? '';
      if (routeSummary.isNotEmpty) {
        summary = routeSummary;
      } else {
        // Try to extract from legs
        final legs = (route['legs'] as List?) ?? [];
        if (legs.isNotEmpty) {
          final firstLeg = legs.first as Map<String, dynamic>;
          final steps = (firstLeg['steps'] as List?) ?? [];
          if (steps.isNotEmpty) {
            // Try to extract road names from steps
            final roadNames = <String>[];
            for (final step in steps.take(5)) {
              final stepMap = step as Map<String, dynamic>;
              final htmlInstructions =
                  stepMap['html_instructions']?.toString() ?? '';
              // Extract road names from instructions (simplified)
              if (htmlInstructions.contains('onto')) {
                final match = RegExp(
                  r'onto\s+([A-Z0-9\s\-]+)',
                ).firstMatch(htmlInstructions);
                if (match != null) {
                  final roadName = match.group(1)?.trim() ?? '';
                  if (roadName.isNotEmpty && !roadNames.contains(roadName)) {
                    roadNames.add(roadName);
                  }
                }
              }
            }
            if (roadNames.isNotEmpty) {
              summary = roadNames.take(2).join(' - ');
            }
          }
        }
      }

      // Extract warnings (tolls, etc.)
      final warnings = <String>[];
      final warningsList = (route['warnings'] as List?) ?? [];
      for (final warning in warningsList) {
        if (warning is String) {
          warnings.add(warning);
        }
      }

      // Check for tolls in summary or legs
      if (summary.toLowerCase().contains('toll') ||
          routeSummary.toLowerCase().contains('toll')) {
        if (!warnings.contains('Tolls')) {
          warnings.add('Tolls');
        }
      }

      // Calculate total distance and duration
      double meters = 0.0;
      int totalSeconds = 0;
      final legs = (route['legs'] as List?) ?? [];
      for (final leg in legs) {
        final dist = (leg as Map)['distance'] as Map?;
        final value = (dist?['value'] ?? 0).toDouble();
        meters += value;

        final duration = (leg as Map)['duration'] as Map?;
        final durationValue = (duration?['value'] ?? 0) as int;
        totalSeconds += durationValue;
      }
      final km = meters / 1000.0;

      routeOptions.add(
        RouteOption(
          polyline: overviewPolyline,
          distanceKm: km,
          durationSeconds: totalSeconds,
          summary: summary,
          warnings: warnings,
          routeIndex: i,
        ),
      );
    }

    // Sort by duration (fastest first)
    routeOptions.sort((a, b) => a.durationSeconds.compareTo(b.durationSeconds));

    return routeOptions;
  }
}
