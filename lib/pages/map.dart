import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location_kel/data/models/place.dart';
import 'package:location_kel/data/models/point.dart';
import 'package:location_kel/data/repository/maps.dart';
import 'package:location_kel/utils/location.dart';
import 'package:location_kel/widgets/place_holders.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<Place> _options = <Place>[];
  Timer? _debounce;

  LatLng _currentCenter = LatLng(0, 0);
  double _currentZoom = 15.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializeMap();
  }

  Future<void> _initializeMap() async {
    try {
      final currentLocation = await getCurrentLocation();
      setState(() {
        _currentCenter = LatLng(
          currentLocation.position.latitude,
          currentLocation.position.longitude,
        );
        _isLoading = false;
      });
      _mapController.move(_currentCenter, _currentZoom);
    } catch (e) {
      debugPrint("Error getting location: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Pilih Tujuan'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: cs.primary),
                    const SizedBox(height: 14),
                    Text(
                      'Mendapatkan lokasi Anda...',
                      style: TextStyle(color: cs.outline, fontSize: 14),
                    ),
                  ],
                ),
              )
            : Stack(
                children: [
                  // ── Peta ──────────────────────────────────────────────
                  Positioned.fill(
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _currentCenter,
                        initialZoom: _currentZoom,
                        maxZoom: 18,
                        minZoom: 3,
                        keepAlive: true,
                        onMapEvent: (event) {
                          if (event is MapEventMove) {
                            setState(() => _currentCenter = event.camera.center);
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c'],
                          userAgentPackageName: 'com.location_kel.app',
                        ),
                      ],
                    ),
                  ),

                  // ── Pin tengah peta ───────────────────────────────────
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.location_pin,
                            color: Color(0xFF212738),
                            size: 48,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          // Offset visual agar ujung pin tepat di titik tengah
                          SizedBox(height: 42),
                        ],
                      ),
                    ),
                  ),

                  // ── Search bar ────────────────────────────────────────
                  Positioned(
                    top: 8,
                    left: 12,
                    right: 12,
                    child: _buildSearchBar(context),
                  ),

                  // ── Saran hasil pencarian ─────────────────────────────
                  if (_options.isNotEmpty)
                    Positioned(
                      top: 68,
                      left: 12,
                      right: 12,
                      child: _buildSuggestionsList(context),
                    ),

                  // ── Tombol zoom & lokasi (kanan tengah) ───────────────
                  Positioned(
                    right: 12,
                    bottom: 168,
                    child: _buildZoomControls(context),
                  ),

                  // ── Panel bawah ───────────────────────────────────────
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: _buildBottomPanel(context),
                  ),
                ],
              ),
      ),
    );
  }

  // ── SEARCH BAR ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.15),
      borderRadius: BorderRadius.circular(12),
      child: TextField(
        controller: _searchController,
        focusNode: _focusNode,
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          hintText: 'Cari lokasi tujuan...',
          hintStyle: TextStyle(fontSize: 14, color: cs.outline),
          prefixIcon: Icon(Icons.search_rounded, color: cs.primary, size: 22),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear_rounded, size: 18, color: cs.outline),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _options.clear();
                    });
                  },
                )
              : null,
        ),
        style: TextStyle(fontSize: 14, color: cs.onSurface),
        onChanged: (value) {
          setState(() {});
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 800), () async {
            if (value.trim().isEmpty) {
              setState(() => _options.clear());
              return;
            }
            try {
              final results = await Maps().searchLocation(value);
              if (mounted) setState(() => _options = results);
            } catch (e) {
              debugPrint('Search error: $e');
            }
          });
        },
      ),
    );
  }

  // ── SARAN PENCARIAN ─────────────────────────────────────────────────────────
  Widget _buildSuggestionsList(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final visible = _options.take(5).toList();

    return Material(
      color: cs.surface,
      elevation: 6,
      shadowColor: Colors.black.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: visible.length,
        separatorBuilder: (_, __) => Divider(
          height: 1,
          thickness: 1,
          indent: 48,
          color: cs.outlineVariant ?? cs.outline.withOpacity(0.2),
        ),
        itemBuilder: (context, index) {
          final place = visible[index];
          return ListTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            leading: Icon(Icons.location_on_outlined, color: cs.primary, size: 20),
            title: Text(
              place.displayName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface),
            ),
            subtitle: Text(
              '${place.position.latitude.toStringAsFixed(5)}, '
              '${place.position.longitude.toStringAsFixed(5)}',
              style: TextStyle(fontSize: 11, color: cs.outline),
            ),
            onTap: () {
              setState(() {
                _currentCenter = LatLng(
                  place.position.latitude,
                  place.position.longitude,
                );
                _searchController.text = place.displayName ?? '';
                _options.clear();
              });
              _mapController.move(_currentCenter, _currentZoom);
              _focusNode.unfocus();
            },
          );
        },
      ),
    );
  }

  // ── TOMBOL ZOOM ──────────────────────────────────────────────────────────────
  Widget _buildZoomControls(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget _iconBtn({
      required IconData icon,
      required String tooltip,
      required VoidCallback onPressed,
    }) {
      return Tooltip(
        message: tooltip,
        child: Material(
          color: cs.surface,
          elevation: 3,
          shadowColor: Colors.black.withOpacity(0.15),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(icon, size: 22, color: cs.onSurface),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _iconBtn(
          icon: Icons.add_rounded,
          tooltip: 'Perbesar',
          onPressed: () {
            setState(() => _currentZoom = (_currentZoom + 1).clamp(3, 18));
            _mapController.move(_currentCenter, _currentZoom);
          },
        ),
        const SizedBox(height: 6),
        _iconBtn(
          icon: Icons.remove_rounded,
          tooltip: 'Perkecil',
          onPressed: () {
            setState(() => _currentZoom = (_currentZoom - 1).clamp(3, 18));
            _mapController.move(_currentCenter, _currentZoom);
          },
        ),
        const SizedBox(height: 6),
        _iconBtn(
          icon: Icons.my_location_rounded,
          tooltip: 'Lokasi saya',
          onPressed: () async {
            try {
              final loc = await getCurrentLocation();
              setState(() {
                _currentCenter = LatLng(
                  loc.position.latitude,
                  loc.position.longitude,
                );
              });
              _mapController.move(_currentCenter, _currentZoom);
            } catch (e) {
              debugPrint('Error: $e');
            }
          },
        ),
      ],
    );
  }

  // ── BOTTOM PANEL ────────────────────────────────────────────────────────────
  Widget _buildBottomPanel(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: cs.outlineVariant ?? cs.outline.withOpacity(0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Info koordinat
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.07),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.place_rounded, size: 16, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  '${_currentCenter.latitude.toStringAsFixed(5)}, '
                  '${_currentCenter.longitude.toStringAsFixed(5)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tombol pilih lokasi
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                final position = Point(
                  latitude: _currentCenter.latitude,
                  longitude: _currentCenter.longitude,
                );
                try {
                  await Maps().getLocationInfo(position);
                } catch (_) {}
                if (mounted) {
                  Navigator.of(context).pop<Place>(Place(
                    displayName: _searchController.text.isNotEmpty
                        ? _searchController.text
                        : 'Lokasi Dipilih',
                    position: position,
                  ));
                }
              },
              icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: const Text(
                'Pilih Lokasi Ini',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}