import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:copilot/config.dart';
import 'package:copilot/models/city_offering_model.dart';
import 'package:copilot/utils/geo.dart';
import 'package:copilot/utils/pricing.dart';

/// Service to extract major cities from a route polyline
class CityExtractionService {
  static const _geocodingUrl =
      'https://maps.googleapis.com/maps/api/geocode/json';
  static const _placesUrl =
      'https://maps.googleapis.com/maps/api/place/nearbysearch/json';

  /// Extract major cities along a route by sampling points from polyline
  /// Returns list of cities with their positions
  Future<List<CityOffering>> extractCitiesFromRoute({
    required String polyline,
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
    required String startAddress,
    required String endAddress,
    int samplePoints = 10, // Number of points to sample along route
  }) async {
    final key = AppConfig.googleMapsApiKey;
    if (key.isEmpty || polyline.isEmpty) {
      // Fallback: return just start and end
      return [
        CityOffering(
          cityName: _extractCityName(startAddress),
          address: startAddress,
          lat: startLat,
          lng: startLng,
          placeId: '',
          order: 0,
          driverOffersRide: false,
          distanceFromStart: 0.0,
        ),
        CityOffering(
          cityName: _extractCityName(endAddress),
          address: endAddress,
          lat: endLat,
          lng: endLng,
          placeId: '',
          order: 1,
          driverOffersRide: false,
          distanceFromStart: haversineKm(
            lat1: startLat,
            lon1: startLng,
            lat2: endLat,
            lon2: endLng,
          ),
        ),
      ];
    }

    // Decode polyline to get route points
    final routePoints = decodePolyline(polyline);
    if (routePoints.isEmpty) {
      // Fallback
      return [
        CityOffering(
          cityName: _extractCityName(startAddress),
          address: startAddress,
          lat: startLat,
          lng: startLng,
          placeId: '',
          order: 0,
          driverOffersRide: false,
          distanceFromStart: 0.0,
        ),
        CityOffering(
          cityName: _extractCityName(endAddress),
          address: endAddress,
          lat: endLat,
          lng: endLng,
          placeId: '',
          order: 1,
          driverOffersRide: false,
          distanceFromStart: haversineKm(
            lat1: startLat,
            lon1: startLng,
            lat2: endLat,
            lon2: endLng,
          ),
        ),
      ];
    }

    // Sample points along the route (excluding start and end)
    final totalPoints = routePoints.length;
    final step = ((totalPoints / (samplePoints + 2)).floor()).toInt();
    final sampledPoints = <({double lat, double lng})>[];

    // Always include start
    sampledPoints.add((lat: startLat, lng: startLng));

    // Sample intermediate points
    for (int i = step; i < totalPoints - step; i += step) {
      if (i < routePoints.length) {
        sampledPoints.add((lat: routePoints[i].lat, lng: routePoints[i].lng));
      }
    }

    // Always include end
    sampledPoints.add((lat: endLat, lng: endLng));

    // Reverse geocode each sampled point to get city names
    final List<CityOffering> cities = [];
    double cumulativeDistance = 0.0;
    double cumulativeTime = 0.0;

    for (int i = 0; i < sampledPoints.length; i++) {
      final point = sampledPoints[i];

      // Calculate distance from start
      if (i > 0) {
        final prevPoint = sampledPoints[i - 1];
        cumulativeDistance += haversineKm(
          lat1: prevPoint.lat,
          lon1: prevPoint.lng,
          lat2: point.lat,
          lon2: point.lng,
        );
      }

      // Reverse geocode to get city name
      final cityInfo = await _reverseGeocode(point.lat, point.lng, key);

      // Only add if it's a significant city (not just a small locality)
      final cityName = cityInfo?['cityName'] as String? ?? '';
      if (cityInfo != null && _isSignificantCity(cityName)) {
        // Check if we already have this city (avoid duplicates)
        final existingCity = cities.firstWhere(
          (c) => c.cityName == cityName,
          orElse: () => CityOffering(
            cityName: '',
            address: '',
            lat: 0,
            lng: 0,
            placeId: '',
            order: -1,
          ),
        );

        if (existingCity.cityName.isEmpty) {
          cities.add(
            CityOffering(
              cityName: cityName,
              address: cityInfo['address'] as String? ?? '',
              lat: point.lat,
              lng: point.lng,
              placeId: cityInfo['placeId'] as String? ?? '',
              order: cities.length,
              driverOffersRide: false, // Default to false, driver will select
              distanceFromStart: cumulativeDistance,
              estimatedArrivalTime: cumulativeTime,
            ),
          );
        }
      }
    }

    // Ensure start and end are always included
    final hasStart = cities.any(
      (c) => (c.lat - startLat).abs() < 0.01 && (c.lng - startLng).abs() < 0.01,
    );
    final hasEnd = cities.any(
      (c) => (c.lat - endLat).abs() < 0.01 && (c.lng - endLng).abs() < 0.01,
    );

    if (!hasStart) {
      cities.insert(
        0,
        CityOffering(
          cityName: _extractCityName(startAddress),
          address: startAddress,
          lat: startLat,
          lng: startLng,
          placeId: '',
          order: 0,
          driverOffersRide: false,
          distanceFromStart: 0.0,
        ),
      );
    }

    if (!hasEnd) {
      final endCityName = _extractCityName(endAddress);
      final hasEndCity = cities.any((c) => c.cityName == endCityName);
      if (!hasEndCity) {
        cities.add(
          CityOffering(
            cityName: endCityName,
            address: endAddress,
            lat: endLat,
            lng: endLng,
            placeId: '',
            order: cities.length,
            driverOffersRide: false,
            distanceFromStart: cumulativeDistance,
          ),
        );
      }
    }

    // Reorder and update order indices
    cities.sort((a, b) => a.distanceFromStart.compareTo(b.distanceFromStart));
    final reorderedCities = <CityOffering>[];
    for (int i = 0; i < cities.length; i++) {
      reorderedCities.add(cities[i].copyWith(order: i));
    }

    return reorderedCities;
  }

  /// Reverse geocode coordinates to get city name
  Future<Map<String, String>?> _reverseGeocode(
    double lat,
    double lng,
    String apiKey,
  ) async {
    try {
      final uri = Uri.parse(_geocodingUrl).replace(
        queryParameters: {
          'latlng': '$lat,$lng',
          'key': apiKey,
          'result_type':
              'locality|administrative_area_level_2|administrative_area_level_1',
        },
      );

      final resp = await http.get(uri);
      if (resp.statusCode != 200) return null;

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;

      final results = (data['results'] as List?) ?? [];
      if (results.isEmpty) return null;

      // Get the first result (most specific)
      final result = results.first as Map<String, dynamic>;
      final addressComponents = (result['address_components'] as List?) ?? [];

      String cityName = '';
      String fullAddress = result['formatted_address']?.toString() ?? '';

      // Extract city name from address components
      for (final component in addressComponents) {
        final comp = component as Map<String, dynamic>;
        final types = (comp['types'] as List?) ?? [];
        if (types.contains('locality')) {
          cityName = comp['long_name']?.toString() ?? '';
          break;
        } else if (types.contains('administrative_area_level_2') &&
            cityName.isEmpty) {
          cityName = comp['long_name']?.toString() ?? '';
        }
      }

      if (cityName.isEmpty) {
        // Fallback: extract from formatted address
        cityName = _extractCityName(fullAddress);
      }

      final placeId = result['place_id']?.toString() ?? '';

      return {'cityName': cityName, 'address': fullAddress, 'placeId': placeId};
    } catch (e) {
      return null;
    }
  }

  /// Extract city name from address string
  String _extractCityName(String address) {
    if (address.isEmpty) return 'Unknown';

    // Try to extract city name (usually first part before comma)
    final parts = address.split(',');
    if (parts.isNotEmpty) {
      return parts.first.trim();
    }
    return address;
  }

  /// Check if a city is significant (not just a small locality)
  bool _isSignificantCity(String cityName) {
    if (cityName.isEmpty) return false;

    // Filter out very short names (likely not cities)
    if (cityName.length < 3) return false;

    // Filter out common non-city terms
    final skipTerms = ['road', 'street', 'lane', 'avenue', 'highway', 'route'];
    final lowerName = cityName.toLowerCase();
    if (skipTerms.any((term) => lowerName.contains(term))) {
      return false;
    }

    return true;
  }
}
