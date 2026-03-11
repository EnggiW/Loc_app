import 'package:hive/hive.dart';
import 'package:latlong2/latlong.dart';

part 'point.g.dart';

final Distance distance = Distance();


@HiveType(typeId: 3)
class Point {
  @HiveField(0)
  late double latitude;
  @HiveField(1)
  late double longitude;

  Point({
    required this.latitude,
    required this.longitude,
  });

  double distanceTo(Point other) {
    final from = LatLng(latitude, longitude);
    final to = LatLng(other.latitude, other.longitude);
    return distance.as(LengthUnit.Meter, from, to); // hasil dalam meter
  }

  Point copy({
    double? latitude,
    double? longitude,
  }) {
    return Point(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  LatLng toLatLng() {
    return LatLng(latitude, longitude);
  }

  Point.fromJson(Map<String, dynamic> json) {
    latitude = _parseCoordinate(json['latitude'] ?? json['lat']);
    longitude = _parseCoordinate(json['longitude'] ?? json['lon']);
  }

  double _parseCoordinate(dynamic value) {
    if (value == null) {
      throw FormatException('Latitude or longitude is null');
    }

    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }

    throw FormatException('Invalid coordinate format: $value');
  }



  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  @override
  String toString() {
    String reminderStr = '{';
    reminderStr = '$reminderStr\n  "latitude": $latitude,';
    reminderStr = '$reminderStr\n  "longitude": $longitude,';
    reminderStr = '$reminderStr\n}';
    return reminderStr;
  }
}
