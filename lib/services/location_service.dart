import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:copilot/models/place_suggestion.dart';

class LocationService {
  static const _baseUrl = 'https://nominatim.openstreetmap.org/search';

  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    if (query.trim().isEmpty) return [];

    // Restrict results to India only using countrycodes filter.
    // Keep results lightweight and consistent for web by limiting and requesting jsonv2.
    // Use a viewbox around India for stronger bias and bounded results to avoid nearby countries.
    // India approx: left=68.1, top=37.1, right=97.4, bottom=6.5
    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'q': query,
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '15',
      'countrycodes': 'in', // India-only suggestions
      'viewbox': '68.1,37.1,97.4,6.5',
      'bounded': '1',
    });

    final response = await http.get(
      uri,
      headers: {
        // Nominatim usage policy recommends including a valid UA and referer
        'User-Agent': 'CoRoute/1.0 (Dreamflow)',
        'Accept': 'application/json',
        // Prefer Indian English labels when available
        'Accept-Language': 'en-IN,en;q=0.9',
      },
    );

    if (response.statusCode == 200) {
      return PlaceSuggestion.listFromNominatim(response.body);
    }
    return [];
  }
}
