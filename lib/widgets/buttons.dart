import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Tombol "Pilih Lokasi" — dipakai di halaman peta
/// ─────────────────────────────────────────────────────────────────────────────
class SelectDestinationButton extends StatelessWidget {
  const SelectDestinationButton({required this.onPressed, Key? key})
      : super(key: key);

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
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
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Tombol ikon bulat kecil untuk zoom dan lokasi
/// ─────────────────────────────────────────────────────────────────────────────
class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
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
}

class ZoomInFloatingButton extends StatelessWidget {
  const ZoomInFloatingButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _MapIconButton(
        icon: Icons.add_rounded,
        tooltip: 'Perbesar',
        onPressed: onPressed,
      );
}

class ZoomOutFloatingButton extends StatelessWidget {
  const ZoomOutFloatingButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _MapIconButton(
        icon: Icons.remove_rounded,
        tooltip: 'Perkecil',
        onPressed: onPressed,
      );
}

class MyLocationFloatingButton extends StatelessWidget {
  const MyLocationFloatingButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _MapIconButton(
        icon: Icons.my_location_rounded,
        tooltip: 'Lokasi saya',
        onPressed: onPressed,
      );
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Tombol "Pilih di Peta"
/// ─────────────────────────────────────────────────────────────────────────────
class ChooseOnMapButton extends StatelessWidget {
  const ChooseOnMapButton({required this.onPressed, Key? key}) : super(key: key);
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(Icons.map_rounded, color: cs.primary),
        label: Text(
          'Pilih di Peta',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: cs.primary,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: BorderSide(color: cs.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────────
/// Tombol "Tambah Reminder"
/// ─────────────────────────────────────────────────────────────────────────────
class AddReminderButton extends StatelessWidget {
  const AddReminderButton({
    required this.onPressed,
    this.buttonText = 'Tambah Pengingat',
    Key? key,
  }) : super(key: key);

  final VoidCallback onPressed;
  final String buttonText;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add_alarm_rounded, size: 20),
        label: Text(
          buttonText,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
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
    );
  }
}
