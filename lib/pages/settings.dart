import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:location_kel/data/app_states.dart';
import 'package:location_kel/pages/about.dart';
import 'package:provider/provider.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  late TextEditingController _radiusController;
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    final appStates = context.read<AppStates>();

    // Pastikan kalau radius kosong/null, diisi 0 biar aman
    _radiusController = TextEditingController(
      text: (appStates.preferredRadius > 0
          ? appStates.preferredRadius
          : 0
      ).toString(),
    );
  }


  @override
  void dispose() {
    _radiusController.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appStates = Provider.of<AppStates>(context);

    return ListView(
      children: [
        // Theme Mode Setting
        ListTile(
          dense: true,
          subtitle: const Text('Set theme mode globally.'),
          title: const Text('Theme Mode'),
          trailing: DropdownButton<String>(
            iconSize: 32,
            value: appStates.themeMode,
            items: ['System', 'Dark', 'Light'].map((value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                appStates.setThemeMode(value);
              }
            },
          ),
        ),

        // Alarm Toggle
        ListTile(
          dense: true,
          subtitle: const Text('Turn alarm on/off globally'),
          title: const Text('Alarm'),
          trailing: Switch(
            value: appStates.notify,
            onChanged: (value) async {
              appStates.setNotify(value);
              if (!value) {
                await _player.stop();
                appStates.setRinging(false);
              } else {
                await _player.setAsset('assets/sound.mp3');
                _player.play();
                appStates.setRinging(true);
              }
            },
          ),
        ),

        // Radius Input
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Default Reminder Radius',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              TextFormField(
                controller: _radiusController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  suffixText: 'm',
                ),
                onChanged: (value) {
                  final parsed = int.tryParse(value);
                  if (parsed != null && parsed > 0) {
                    appStates.setPreferredRadius(parsed); // ini akan menyimpan radius terakhir
                  }
                },

              ),
            ],
          ),
        ),

        const Divider(
          height: 16,
          thickness: 1,
          endIndent: 16,
          indent: 16,
        ),

        // About Page
        ListTile(
          dense: true,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutPage()),
            );
          },
          title: const Text('About'),
          leading: Icon(
            Icons.info_rounded,
            color: Theme.of(context).colorScheme.onBackground,
          ),
        ),
      ],
    );
  }
}
