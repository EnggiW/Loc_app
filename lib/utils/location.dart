import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:location_kel/data/app_states.dart';
import 'package:location_kel/data/models/place.dart';
import 'package:location_kel/data/models/point.dart';
import 'package:provider/provider.dart';
import 'dart:async';

final AudioPlayer player = AudioPlayer();

Future<bool> _checkPermissions() async {
  bool isServiceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!isServiceEnabled) {
    return Future.error('Layanan lokasi dinonaktifkan.');
  }

  LocationPermission permission = await Geolocator.checkPermission();
  
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      return Future.error('Izin lokasi ditolak');
    }
  }

  if (permission == LocationPermission.deniedForever) {
    return Future.error('Izin lokasi ditolak secara permanen. Silakan aktifkan di pengaturan.');
  }

  // Khusus Android: Minta izin background jika sudah dapat izin foreground
  if (defaultTargetPlatform == TargetPlatform.android && 
      permission != LocationPermission.always) {
    // Requesting background location usually requires a separate prompt or rationale on Android 11+
    // For now, we inform that background track works better with 'Always'
    debugPrint("Background location works best with 'Always' permission.");
  }

  return true;
}

StreamSubscription<Position>? positionStream;

void handlePositionUpdates(BuildContext context) {
  final appStates = Provider.of<AppStates>(context, listen: false);

  late LocationSettings locationSettings;

  if (defaultTargetPlatform == TargetPlatform.android) {
    locationSettings = AndroidSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
      intervalDuration: const Duration(seconds: 10),
      foregroundNotificationConfig: const ForegroundNotificationConfig(
        notificationText: "Pelacakan lokasi aktif di latar belakang",
        notificationTitle: "GeoRemind – Aktif",
        enableWakeLock: true,
      ),
    );
  } else if (defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    locationSettings = AppleSettings(
      accuracy: LocationAccuracy.best,
      activityType: ActivityType.fitness,
      distanceFilter: 0,
      pauseLocationUpdatesAutomatically: true,
      showBackgroundLocationIndicator: false,
    );
  } else {
    locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
    );
  }

  positionStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen(
        (value) async {
      final currentPosition = Point(
        latitude: value.latitude,
        longitude: value.longitude,
      );
      appStates.updateLocation(currentPosition);
    },
    cancelOnError: true,
    onError: (error, stackTrace) {
      appStates.setListening(false);
      debugPrint("Geolocator Error: ${error.toString()}");
      debugPrint(stackTrace.toString());
    },
  );
}

String? pointValidate(String? value, {String? message = 'Not a number', double limit = 1.0}) {
  if (value == null || value == '') {
    return message;
  } else {
    final validNumber = double.tryParse(value);
    if (validNumber == null || validNumber > limit || validNumber < -limit) {
      return message;
    }
  }
  return null;
}

Future<Place> getCurrentLocation() async {
  await _checkPermissions().onError(
        (error, stackTrace) => Future.error(error!, stackTrace),
  );

  final position = await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.best,
    timeLimit: const Duration(seconds: 20),
  );

  final point = Point(
    latitude: position.latitude,
    longitude: position.longitude,
  );

  return Place(position: point);
}
