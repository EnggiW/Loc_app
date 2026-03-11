import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:just_audio/just_audio.dart';
import 'package:latlong2/latlong.dart';
import 'package:location_kel/data/app_states.dart';
import 'package:location_kel/data/models/place.dart';
import 'package:location_kel/data/models/point.dart';
import 'package:location_kel/widgets/place_holders.dart';
import 'package:provider/provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../utils/location.dart';
import 'package:permission_handler/permission_handler.dart';

class RemindersList extends StatefulWidget {
  const RemindersList({super.key});

  @override
  State<RemindersList> createState() => _RemindersListState();
}

class _RemindersListState extends State<RemindersList> {
  Place? _currentLocation;
  late StreamSubscription<Position> _positionStream;
  bool _locationLoading = true;
  bool _locationError = false;
  final Distance _distance = const Distance();
  final appStates = AppStates();
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final Set<String> _sudahNotifikasi = {}; // simpan ID reminder yang sudah dikasih notif
  final AudioPlayer player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _initLocationService();
  }

  @override
  void dispose() {
    _positionStream.cancel();
    super.dispose();
  }


  /// Hitung jarak antara dua titik (dalam meter)
  double _hitungJarakTitik({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    return Distance().as(
      LengthUnit.Meter,
      LatLng(lat1, lon1),
      LatLng(lat2, lon2),
    );
  }

  /// Hitung sisa jarak ke dalam radius (0 jika sudah di dalam)
  double _hitungJarakKeRadius({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
    required double radiusMeter,
  }) {
    final jarakTitik = _hitungJarakTitik(
      lat1: lat1,
      lon1: lon1,
      lat2: lat2,
      lon2: lon2,
    );
    return (jarakTitik - radiusMeter).clamp(0, double.infinity);
  }


  Future<void> _initLocationService() async {
    try {
      // Cek apakah GPS aktif
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _locationError = true;
            _locationLoading = false;
          });
        }
        return;
      }

      // Cek izin lokasi
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _locationError = true;
              _locationLoading = false;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _locationError = true;
            _locationLoading = false;
          });
        }
        return;
      }

      // Posisi awal
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );

      if (mounted) {
        setState(() {
          _currentLocation = Place(
            position: Point(
              latitude: position.latitude,
              longitude: position.longitude,
            ),
            displayName: 'Current Location',
          );
          _locationLoading = false;
        });
      }

      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 0, 
        ),
      ).listen((Position position) {
        if (mounted) {
          final currentPoint = Point(
            latitude: position.latitude,
            longitude: position.longitude,
          );

          // Update UI
          setState(() {
            _currentLocation = Place(
              position: currentPoint,
              displayName: 'Current Location',
            );
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = true;
          _locationLoading = false;
        });
      }
    }
  }

  String _formatNumber(num number) {
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
    );
  }

  @override
  Widget build(BuildContext context) {
    final appStates = Provider.of<AppStates>(context);
    final preferredRadius = appStates.preferredRadius;

    if (_locationLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_locationError) {
      return const EmptySpace(comment: 'Location service unavailable');
    }

    final reminders = appStates.reminderAll().reversed.toList();

    if (reminders.isEmpty) {
      return const EmptySpace(comment: 'No reminders');
    }

    return RefreshIndicator(
      onRefresh: () async {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation,
        );

        if (mounted) {
          setState(() {
            _currentLocation = Place(
              position: Point(
                latitude: position.latitude,
                longitude: position.longitude,
              ),
              displayName: 'Current Location',
            );
          });
        }

        // Perbarui state di AppStates
        appStates.updateLocation(
          Point(latitude: position.latitude, longitude: position.longitude),
        );
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: reminders.length,
        itemBuilder: (context, index) {
          final reminder = reminders[index];
          final radius = reminder.place.radius ?? preferredRadius.toDouble();
          final distance = _hitungJarakTitik(
            lat1: reminder.place.position.latitude,
            lon1: reminder.place.position.longitude,
            lat2: _currentLocation!.position.latitude,
            lon2: _currentLocation!.position.longitude,
          );

          final remainderDistance = _hitungJarakKeRadius(
            lat1: reminder.place.position.latitude,
            lon1: reminder.place.position.longitude,
            lat2: _currentLocation!.position.latitude,
            lon2: _currentLocation!.position.longitude,
            radiusMeter: radius.toDouble(),
          );

          // progress = 0 kalau masih jauh, 1 kalau sudah dalam radius
          final progressValue = (1 - (remainderDistance / radius)).clamp(0.0, 1.0);


          final isSelected = appStates.selectedRead(id: reminder.id);
          final isSelecting = appStates.selectedAll().isNotEmpty;


          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isSelecting) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Icon(
                      isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Card(
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          if (isSelecting) {
                            isSelected
                                ? appStates.selectedDelete(reminder.id)
                                : appStates.selectedAdd(reminder.id);
                          }
                        },
                        onLongPress: () {
                          if (!isSelecting) {
                            appStates.selectedAdd(reminder.id);
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LinearProgressIndicator(
                              minHeight: 6,
                              value: progressValue,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                reminder.isArrived
                                    ? Theme.of(context).colorScheme.secondary
                                    : Theme.of(context).colorScheme.primary,
                              ),
                              backgroundColor:
                              Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            ),

                            Padding(
                              padding:
                              const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    reminder.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 12),
                                  // Tombol "Lihat Catatan" jika notes ada dan tidak kosong
                                  if (reminder.notes != null &&
                                      reminder.notes!.trim().isNotEmpty) ...[
                                    Align(
                                      alignment: Alignment.center,
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.note_outlined, size: 18),
                                        label: const Text(
                                          'Lihat Catatan',
                                          style: TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        onPressed: () {
                                          showModalBottomSheet(
                                            context: context,
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                                            ),
                                            isScrollControlled: true,
                                            builder: (context) => Padding(
                                              padding: EdgeInsets.only(
                                                left: 20,
                                                right: 20,
                                                top: 20,
                                                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                                              ),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Center(
                                                    child: Container(
                                                      width: 30,
                                                      height: 5,
                                                      margin: const EdgeInsets.only(bottom: 12),
                                                      decoration: BoxDecoration(
                                                        color: Colors.grey[400],
                                                        borderRadius: BorderRadius.circular(10),
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    'Catatan',
                                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                                                  ),
                                                  const SizedBox(height: 12),
                                                  ConstrainedBox(
                                                    constraints: BoxConstraints(
                                                      maxHeight: MediaQuery.of(context).size.height * 0.3,
                                                    ),
                                                    child: SingleChildScrollView(
                                                      child: Text(
                                                        reminder.notes!,
                                                        style: Theme.of(context).textTheme.bodyMedium,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 16),
                                                  Align(
                                                    alignment: Alignment.centerRight,
                                                    child: TextButton(
                                                      onPressed: () => Navigator.pop(context),
                                                      child: Text(
                                                        'Tutup',
                                                        style: TextStyle(
                                                          color: Theme.of(context).colorScheme.primary,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],

                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.directions_walk_rounded,
                                            size: 20,
                                            color: Theme.of(context).colorScheme.primary),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            '${_formatNumber(distance)} m',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: Theme.of(context).colorScheme.primary,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                                          child: Container(
                                            height: 20,
                                            width: 1,
                                            color: Theme.of(context).dividerColor,
                                          ),
                                        ),
                                        Icon(Icons.radar_rounded,
                                            size: 20,
                                            color: reminder.isArrived
                                                ? Theme.of(context).colorScheme.secondary
                                                : Theme.of(context).hintColor),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            '${_formatNumber(remainderDistance)} m',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: reminder.isArrived
                                                  ? Theme.of(context).colorScheme.secondary
                                                  : Theme.of(context).hintColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor.withOpacity(0.2)),

                            // Bottom Row: Switch + Location
                            Padding(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Switch(
                                    value: reminder.isTracking,
                                    activeColor: Theme.of(context).colorScheme.primary,
                                    onChanged: (value) {
                                      appStates.reminderUpdate(
                                        reminder.copy(isTracking: value),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          reminder.place.displayName ?? 'Lokasi tidak diketahui',
                                          textAlign: TextAlign.right,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Radius: ${_formatNumber(reminder.place.radius?.toDouble() ?? preferredRadius.toDouble())} m',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}