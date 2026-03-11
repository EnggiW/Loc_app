import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:just_audio/just_audio.dart'; // audio alarm
import 'package:location_kel/data/models/place.dart';
import 'package:location_kel/data/models/point.dart';
import 'package:location_kel/data/models/reminder.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vibration/vibration.dart';

// Hive boxes (global)
late Box boxReminders;
late Box boxFavorites;
late Box boxPreferences;

class AppStates extends ChangeNotifier {
  List<Reminder> _reminders = <Reminder>[];
  List<Place> _favoritePlaces = <Place>[];
  List<String> _selected = <String>[];


  bool notify = true;
  String themeMode = 'System';
  int _preferredRadius = 1000;
  int get preferredRadius => _preferredRadius;
  late Point _currentPosition;
  final AudioPlayer _player = AudioPlayer();
  bool ringing = false;
  bool listening = false;
  bool loaded = false;
  int bottomNavBarIndex = 0;

  // Local Notifications
  final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();
  final Set<String> _notifiedReminders = {}; // untuk mencegah double notif

  AppStates() {
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings =
        InitializationSettings(android: androidInit, iOS: iosInit);
    await _notifications.initialize(initSettings);

    // Minta izin notifikasi (Android 13+)
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  Future<void> _showNotification(String id, String title, String body) async {
    if (_notifiedReminders.contains(id)) return;

    final androidDetails = AndroidNotificationDetails(
      'geofence_channel',
      'Pengingat Lokasi',
      channelDescription: 'Notifikasi saat kamu masuk radius pengingat',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Pengingat aktif',
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 800]),
      playSound: true,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final platformDetails =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _notifications.show(id.hashCode, title, body, platformDetails);
    _notifiedReminders.add(id);
  }

  void setPreferredRadius(int radius) {
    _preferredRadius = radius > 0 ? radius : 0;
    notifyListeners();
  }

  Future<void> updateLocation(Point currentPosition) async {
    _currentPosition = currentPosition;
    bool hasChanged = false;

    for (int i = 0; i < _reminders.length; i++) {
      final reminder = _reminders[i];
      if (!reminder.isTracking) continue;

      final radius = reminder.place.radius ?? _preferredRadius.toDouble();
      final distance = reminder.remainderDistance(currentPosition);

      // Masuk radius
      if (distance <= radius && !reminder.isArrived) {
        _reminders[i] = reminder.copy(isArrived: true);
        hasChanged = true;

        if (notify) {
          // 1. Putar alarm audio
          if (!ringing) {
            try {
              await _player.setAsset('assets/sound.mp3');
              _player.setLoopMode(LoopMode.one);
              _player.play();
              ringing = true;
            } catch (e) {
              debugPrint('Error playing alarm: $e');
            }
          }

          // 2. Vibrasi pola panjang
          final hasVibrator = await Vibration.hasVibrator() ?? false;
          if (hasVibrator) {
            Vibration.vibrate(
              pattern: [0, 600, 200, 600, 200, 1000],
              intensities: [0, 255, 0, 255, 0, 255],
            );
          }

          // 3. Tampilkan notifikasi system
          await _showNotification(
            reminder.id,
            '📍 ${reminder.title}',
            'Kamu sudah masuk area pengingat: ${reminder.place.displayName ?? 'Lokasi'} (radius ${radius.toInt()} m)',
          );
        }
      }

      // Keluar radius
      else if (distance > radius && reminder.isArrived) {
        _reminders[i] = reminder.copy(isArrived: false);
        hasChanged = true;

        // Stop alarm jika tidak ada reminder lain yang masih aktif
        if (ringing) {
          final stillInsideAny =
              _reminders.any((r) => r.isTracking && r.isArrived);
          if (!stillInsideAny) {
            await _player.stop();
            Vibration.cancel();
            ringing = false;
          }
        }

        // Reset tanda notifikasi agar bisa muncul lagi saat masuk ulang
        _notifiedReminders.remove(reminder.id);
      }
    }

    if (hasChanged) notifyListeners();
  }


  // --------- Reminder CRUD ---------
  Reminder? reminderRead({int? index, String? id}) {
    if (index != null) {
      return _reminders[index];
    } else if (id != null) {
      for (int i = 0; i < _reminders.length; ++i) {
        if (_reminders[i].id == id) {
          return _reminders[i];
        }
      }
      return null;
    } else {
      return null;
    }
  }

  void reminderAdd(Reminder reminder) {
    final index = _reminders.indexWhere((element) => element.id == reminder.id);
    if (index != -1) return;
    _reminders.add(reminder);
    notifyListeners();
  }

  void reminderUpdate(Reminder reminder) {
    final index = _reminders.indexWhere((element) => element.id == reminder.id);
    if (index == -1) return;
    _reminders[index] = reminder;
    notifyListeners();
  }

  void reminderDelete({int? index, String? id}) {
    if (index != null) {
      _reminders.removeAt(index);
    } else if (id != null) {
      for (int i = 0; i < _reminders.length; ++i) {
        if (_reminders[i].id == id) {
          _reminders.removeAt(i);
        }
      }
    } else {
      return;
    }
    notifyListeners();
  }

  List<Reminder> arrivalAll() {
    return _reminders
        .where((element) => element.isArrived == true && element.isTracking == true)
        .toList();
  }

  List<Reminder> reminderAll() {
    return _reminders;
  }

  void reminderAddAll(List<Reminder> reminders) {
    _reminders = reminders;
    notifyListeners();
  }

  void reminderClear() {
    _reminders.clear();
  }

  void favoriteAdd(Place place) {
    if (!_favoritePlaces.contains(place)) {
      _favoritePlaces.add(place);
      notifyListeners();
    }
  }

  Place? favoriteRead(int index) {
    if (index >= _favoritePlaces.length || index < 0) return null;
    return _favoritePlaces[index];
  }

  void favoriteDelete(int index) {
    if (index >= _favoritePlaces.length || index < 0) return;
    _favoritePlaces.removeAt(index);
    notifyListeners();
  }

  void favoriteClear() {
    _favoritePlaces.clear();
  }

  List<Place> favoriteAll() {
    return _favoritePlaces;
  }

  void favoriteAddAll(List<Place> places) {
    _favoritePlaces = places;
    notifyListeners();
  }

  void setCurrent(Point current) {
    _currentPosition = current;
    notifyListeners();
  }

  Point getCurrent() {
    return _currentPosition;
  }

  void setRinging(bool state) {
    ringing = state;
    notifyListeners();
  }

  void setNotify(bool state) {
    notify = state;
    notifyListeners();
  }

  void setListening(bool state) {
    listening = state;
    notifyListeners();
  }

  void setThemeMode(String mode) {
    themeMode = mode;
    notifyListeners();
  }

  void setBottomNavBarIndex(int index) {
    bottomNavBarIndex = index;
    notifyListeners();
  }

  void selectedAdd(String id) {
    _selected.add(id);
    notifyListeners();
  }

  void selectedDelete(String id) {
    _selected.removeWhere((element) => element == id);
    notifyListeners();
  }

  bool selectedRead({int? index, String? id}) {
    if (index != null) {
      final id = _reminders[index].id;
      for (int i = 0; i < _selected.length; ++i) {
        if (id == _selected[i]) {
          return true;
        }
      }
      return false;
    } else if (id != null) {
      for (int i = 0; i < _selected.length; ++i) {
        if (_selected[i] == id) {
          return true;
        }
      }
      return false;
    } else {
      return false;
    }
  }

  void selectedClear() {
    _selected.clear();
    notifyListeners();
  }

  List<String> selectedAll() {
    return _selected;
  }

  void setLoaded(bool state) {
    loaded = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}


