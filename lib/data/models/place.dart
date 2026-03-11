import 'package:hive/hive.dart';
import 'point.dart';

part 'place.g.dart';

@HiveType(typeId: 2)
class Place {
  @HiveField(0)
  final Point position;
  @HiveField(1)
  final int radius;
  @HiveField(2)
  final String? displayName;

  Place({
    required this.position,
    this.radius = 100,
    this.displayName,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      position: Point.fromJson(json['position'] ?? json),
      radius: json['radius'] ?? 100,
      displayName: json['display_name'] ?? json['displayName'] ?? 'Unknown Location',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'position': Point(
        latitude: position.latitude,
        longitude: position.longitude,
      ),
      'radius': radius,
      'display_name': displayName,
    };
  }

  @override
  String toString() {
    String reminderStr = '{';
    reminderStr = '$reminderStr\n  "position": $position,';
    reminderStr = '$reminderStr\n  "radius": $radius,';
    reminderStr = '$reminderStr\n  "display_name": "$displayName",';
    reminderStr = '$reminderStr\n}';
    return reminderStr;
  }
}
