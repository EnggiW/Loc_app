import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:location_kel/data/models/place.dart';
import 'package:location_kel/data/models/point.dart';
import 'package:location_kel/data/services/osm_apis.dart';

class Maps {
  final OsmApis _osmApis;
  final http.Client _client;

  // Constructor with dependency injection
  Maps({
    http.Client? client,
    OsmApis? osmApis,
  })  : _client = client ?? http.Client(),
        _osmApis = osmApis ?? OsmApis();

  Future<List<Point>> getDirections({
    required Point origin,
    required Point destination,
  }) async {
    try {
      // Validate coordinates first
      if (!_isValidCoordinate(origin) || !_isValidCoordinate(destination)) {
        throw Exception('Invalid coordinates provided');
      }

      // Use Uri.https for safer URL construction
      final uri = Uri.https(
        'router.project-osrm.org',
        '/route/v1/driving/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}',
        {
          'overview': 'full',
          'geometries': 'geojson',
        },
      );

      final response = await _client.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Add null checks for API response
        if (data['routes'] == null || data['routes'].isEmpty) {
          throw Exception('No routes found in response');
        }

        final geometry = data['routes'][0]['geometry'];
        if (geometry == null || geometry['coordinates'] == null) {
          throw Exception('Invalid geometry data in response');
        }

        final coords = (geometry['coordinates'] as List).cast<List<dynamic>>();

        return coords
            .map((coord) => Point(
          latitude: _parseCoordinate(coord[1]),
          longitude: _parseCoordinate(coord[0]),
        ))
            .toList();
      } else {
        // Parse error message if available
        final errorMessage = _parseErrorMessage(response);
        throw Exception('Failed to fetch directions: $errorMessage (Status code: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Error getting directions: ${e.toString()}');
    }
  }

  Future<Place> getLocationInfo(Point position) async {
    try {
      if (!_isValidCoordinate(position)) {
        throw Exception('Invalid position coordinates');
      }

      final location = await _osmApis.reverse(position);
      return Place.fromJson(location as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Error getting location info: ${e.toString()}');
    }
  }

  Future<List<Place>> searchLocation(String locationName) async {
    try {
      if (locationName.trim().isEmpty) {
        return [];
      }

      final locations = await _osmApis.search(locationName);
      return locations.map((e) => Place.fromJson(e)).toList();
    } catch (e) {
      throw Exception('Error searching location: ${e.toString()}');
    }
  }

  // Helper methods
  bool _isValidCoordinate(Point point) {
    return point.latitude >= -90 &&
        point.latitude <= 90 &&
        point.longitude >= -180 &&
        point.longitude <= 180;
  }

  double _parseCoordinate(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  String _parseErrorMessage(http.Response response) {
    try {
      final errorData = json.decode(response.body);
      return errorData['message'] ?? errorData['error'] ?? 'Unknown error';
    } catch (_) {
      return 'Unknown error';
    }
  }
}