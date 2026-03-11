import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:location_kel/data/app_states.dart';
import 'package:location_kel/pages/arrival_list.dart';
import 'package:location_kel/pages/favorites_list.dart';
import 'package:location_kel/pages/reminders_search.dart';
import 'package:location_kel/pages/settings.dart';
import 'package:location_kel/pages/reminders_new.dart';
import 'package:location_kel/utils/database_ops.dart';
import 'package:location_kel/utils/location.dart' as location;
import 'package:location_kel/widgets/bottom_nav_bar.dart';
import 'package:location_kel/pages/reminders_list.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePage();
}

class _HomePage extends State<HomePage> with WidgetsBindingObserver {
  static const List<Widget> _navWidgetList = [
    RemindersList(),
    FavoritesList(),
    Settings(),
  ];

  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    location.positionStream?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    writeData(context);
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        readData(context);
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        writeData(context);
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appStates = Provider.of<AppStates>(context);
    final cs = Theme.of(context).colorScheme;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      if (!appStates.listening) {
        location.getCurrentLocation().then((value) {
          appStates.setCurrent(value.position);
          location.handlePositionUpdates(context);
          appStates.setListening(true);
        });
      }
      if (!appStates.loaded) {
        readData(context);
        appStates.setLoaded(true);
      }
    });

    final isSelecting = appStates.selectedAll().isNotEmpty;
    final isOnHome = appStates.bottomNavBarIndex == 0;
    final isOnFavs = appStates.bottomNavBarIndex == 1;

    return WillPopScope(
      onWillPop: () async {
        if (isSelecting) {
          appStates.selectedClear();
          return false;
        }
        writeData(context);
        return true;
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        resizeToAvoidBottomInset: false,
        // ── APP BAR ──────────────────────────────────────────────────────
        appBar: AppBar(
          centerTitle: false,
          title: isSelecting
              ? Text(
                  '${appStates.selectedAll().length} dipilih',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                )
              : const Text(
                  'GeoRemind',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                ),
          leading: isSelecting
              ? IconButton(
                  tooltip: 'Batalkan pilihan',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => appStates.selectedClear(),
                )
              : null,
          actions: [
            // ── Mode seleksi aktif ──
            if (isSelecting) ...[
              // Tambah ke favorit
              IconButton(
                tooltip: 'Tambah ke favorit',
                icon: const Icon(Icons.favorite_rounded),
                color: cs.primary,
                onPressed: () {
                  for (final id in appStates.selectedAll()) {
                    final r = appStates.reminderRead(id: id);
                    if (r != null) appStates.favoriteAdd(r.place);
                  }
                  appStates.selectedClear();
                },
              ),
              // Edit (hanya 1 item)
              if (appStates.selectedAll().length == 1)
                IconButton(
                  tooltip: 'Edit pengingat',
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () {
                    final r = appStates.reminderRead(
                        id: appStates.selectedAll().first);
                    if (r != null) {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => RemindersNew(
                          appBarTitle: 'Edit Pengingat',
                          title: r.title,
                          latitude: r.place.position.latitude.toString(),
                          longitude: r.place.position.longitude.toString(),
                          notes: r.notes,
                          id: r.id,
                        ),
                      ));
                    }
                    appStates.selectedClear();
                  },
                ),
              // Hapus
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_rounded),
                color: cs.error,
                onPressed: () {
                  for (final id in appStates.selectedAll()) {
                    appStates.reminderDelete(id: id);
                  }
                  appStates.selectedClear();
                },
              ),
            ],

            // ── Mode normal ──
            if (!isSelecting) ...[
              // Hapus semua favorit (hanya tab favorit)
              if (isOnFavs && appStates.favoriteAll().isNotEmpty)
                IconButton(
                  tooltip: 'Hapus semua favorit',
                  icon: const Icon(Icons.delete_sweep_rounded),
                  onPressed: () => _showHapusFavoritDialog(context, appStates),
                ),
              // Cari (hanya tab beranda)
              if (isOnHome)
                IconButton(
                  tooltip: 'Cari pengingat',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RemindersSearch()),
                  ),
                ),
              // Toggle alarm
              IconButton(
                tooltip: appStates.notify ? 'Matikan alarm' : 'Aktifkan alarm',
                icon: Icon(
                  appStates.notify
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  color: appStates.notify ? cs.primary : cs.outline,
                ),
                onPressed: () async {
                  if (appStates.notify) {
                    await _player.stop();
                    appStates.setRinging(false);
                    appStates.setNotify(false);
                  } else {
                    appStates.setNotify(true);
                  }
                },
              ),
            ],
          ],
        ),

        // ── BOTTOM NAV BAR ────────────────────────────────────────────────
        bottomNavigationBar: const AppBottomNavBar(),

        // ── FAB (hanya tab beranda, tidak dalam mode seleksi) ─────────────
        floatingActionButton: isOnHome && !isSelecting
            ? FloatingActionButton.extended(
                elevation: 2,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => RemindersNew()),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Tambah',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              )
            : null,

        // ── BODY ──────────────────────────────────────────────────────────
        body: SafeArea(
          child: isOnHome
              ? Column(
                  children: [
                    _buildInfoBanner(context, appStates),
                    Expanded(child: _navWidgetList[0]),
                  ],
                )
              : _navWidgetList[appStates.bottomNavBarIndex],
        ),
      ),
    );
  }

  // ── Banner info radius di tab beranda ──────────────────────────────────────
  Widget _buildInfoBanner(BuildContext context, AppStates appStates) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          // Kartu sambutan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cs.primary, cs.primary.withOpacity(0.75)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.waving_hand_rounded,
                      size: 24, color: Colors.white),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Selamat datang 👋\nMau kemana hari ini?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Kartu info radius
          InkWell(
            onTap: () => appStates.setBottomNavBarIndex(2),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cs.primary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.primary.withOpacity(0.15)),
              ),
              child: Row(
                children: [
                  Icon(Icons.radar_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ketuk untuk mengatur radius notifikasi',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: cs.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ── Dialog konfirmasi hapus favorit ───────────────────────────────────────
  void _showHapusFavoritDialog(BuildContext context, AppStates appStates) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Semua Favorit?'),
        content: const Text('Semua daftar favorit akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              appStates.favoriteClear();
              Navigator.pop(context);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
