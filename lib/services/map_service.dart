import 'package:http/http.dart' as http;
import 'dart:convert';

class MapService {
  // No API key required for Nominatim!
  static Future<String?> getLocationName(double lat, double lng) async {
    // OpenStreetMap Nominatim endpoint
    final url = 'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng';

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          // Nominatim requires a User-Agent header to identify your app.
          // Replace this with your app's name and an email address.
          'User-Agent': 'PhotoMapApp/1.0 (your_email@example.com)',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Nominatim returns the full address in 'display_name'
        if (data['display_name'] != null) {
          return data['display_name'];
        }
      }
    } catch (e) {
      print('Error fetching location from OSM: $e');
    }
    return null;
  }
}