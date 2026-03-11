import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:location_kel/data/models/point.dart';

class OsmApis {
  static const String osmBaseUrl = 'https://nominatim.openstreetmap.org';
  final http.Client _client;

  OsmApis() : _client = http.Client();

  final Map<String, String> _headers = {
    'User-Agent': 'location_kel/1.0 (enggiwira.work@gmail.com)', // Ganti dengan nama dan email kamu
  };

  Future<dynamic> reverse(Point position) async {
    final String reverseUrl =
        '$osmBaseUrl/reverse?format=json&lat=${position.latitude}&lon=${position.longitude}&zoom=16&addressdetails=1';

    try {
      final response = await _client.get(
        Uri.parse(reverseUrl),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        return Future.error('HTTP Error: ${response.statusCode}');
      }

      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error, stackTrace) {
      return Future.error(error, stackTrace);
    }
  }

  Future<List<dynamic>> search(String searchValue) async {
    final String searchUrl =
        '$osmBaseUrl/search?q=$searchValue&format=json&polygon_geojson=1&addressdetails=1';

    try {
      final response = await _client.get(
        Uri.parse(searchUrl),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        return Future.error('HTTP Error: ${response.statusCode}');
      }

      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error, stackTrace) {
      return Future.error(error, stackTrace);
    }
  }

  void dispose() {
    _client.close();
  }
}
