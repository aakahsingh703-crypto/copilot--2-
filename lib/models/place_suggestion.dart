import 'dart:convert';

class PlaceSuggestion {
  final String placeId;
  final String primaryText; // e.g., name/city
  final String fullAddress; // human readable complete address
  final double latitude;
  final double longitude;

  PlaceSuggestion({
    required this.placeId,
    required this.primaryText,
    required this.fullAddress,
    required this.latitude,
    required this.longitude,
  });

  factory PlaceSuggestion.fromNominatim(Map<String, dynamic> json) {
    final displayName = (json['display_name'] ?? '').toString();
    final lat = double.tryParse(json['lat']?.toString() ?? '') ?? 0.0;
    final lon = double.tryParse(json['lon']?.toString() ?? '') ?? 0.0;
    final placeId = (json['place_id'] ?? '').toString();
    final name = (json['name'] ?? '').toString();

    // Derive primary text: prefer `name`, else take the first component of display_name
    String primary;
    if (name.isNotEmpty) {
      primary = name;
    } else if (displayName.contains(',')) {
      primary = displayName.split(',').first.trim();
    } else {
      primary = displayName;
    }

    return PlaceSuggestion(
      placeId: placeId,
      primaryText: primary,
      fullAddress: displayName,
      latitude: lat,
      longitude: lon,
    );
  }

  static List<PlaceSuggestion> listFromNominatim(String body) {
    final data = jsonDecode(body);
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(PlaceSuggestion.fromNominatim)
          .toList();
    }
    return [];
  }
}
