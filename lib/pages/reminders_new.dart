import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:location_kel/data/app_states.dart';
import 'package:location_kel/data/models/place.dart';
import 'package:location_kel/data/models/point.dart';
import 'package:location_kel/data/models/reminder.dart';
import 'package:location_kel/widgets/buttons.dart';
import 'package:location_kel/pages/map.dart';
import 'package:location_kel/utils/location.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

class RemindersNew extends StatefulWidget {
  const RemindersNew({
    super.key,
    this.title = '',
    this.latitude = '',
    this.longitude = '',
    this.radius = '',
    this.notes,
    this.id,
    this.appBarTitle = 'Pengingat Baru',
  });

  final String title;
  final String latitude;
  final String longitude;
  final String radius;
  final String? notes;
  final String? id;
  final String appBarTitle;

  @override
  State<RemindersNew> createState() => _RemindersNew();
}

class _RemindersNew extends State<RemindersNew> {
  final _locationFormKey = GlobalKey<FormState>();
  final _titleFormKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _latitudeController = TextEditingController();
  final TextEditingController _longitudeController = TextEditingController();
  final TextEditingController _radiusController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  Place? pickedLocation;

  @override
  void initState() {
    _titleController.text = widget.title;
    _latitudeController.text = widget.latitude;
    _longitudeController.text = widget.longitude;
    _radiusController.text = widget.radius;
    _notesController.text = widget.notes ?? '';
    super.initState();

  }

  @override
  void dispose() {
    super.dispose();
    _titleController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appStates = Provider.of<AppStates>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(widget.appBarTitle),
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
          ),
          margin: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 16,
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  children: [
                    Form(
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      key: _titleFormKey,
                      child: TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.only(
                            left: 12,
                            right: 12,
                          ),
                          filled: true,
                          errorStyle: TextStyle(
                            fontFamily: 'Fantasque',
                          ),
                          hintText: 'Ingatkan saya untuk...',
                          labelText: 'Judul Pengingat',
                        ),
                        style: const TextStyle(
                          fontFamily: 'Fantasque',
                          fontWeight: FontWeight.normal,
                        ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Masukkan kegiatan mu';
                            }
                            return null;
                          }
                      ),
                    ),
                    const SizedBox(
                      height: 32,
                    ),
                    Container(
                      padding: const EdgeInsets.only(
                        bottom: 16,
                      ),
                      child: const Text(
                        'Tujuan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Form(
                      key: _locationFormKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _latitudeController,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                filled: true,
                                errorStyle: TextStyle(
                                  fontFamily: 'Fantasque',
                                ),
                                labelText: 'Lintang',
                                hintText: '-6.12345',
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.deny(
                                    RegExp(r'^[+\-]?[0]{1}[^.]')),
                              ],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                signed: true,
                                decimal: true,
                              ),
                              style: const TextStyle(
                                fontFamily: 'Fantasque',
                              ),
                              validator: (value) {
                                return pointValidate(
                                  value,
                                  message: 'Lintang tidak valid',
                                  limit: 90,
                                );
                              },
                            ),
                          ),
                          const SizedBox(
                            width: 8,
                          ),
                          Expanded(
                            child: TextFormField(
                              controller: _longitudeController,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                filled: true,
                                errorStyle: TextStyle(
                                  fontFamily: 'Fantasque',
                                ),
                                labelText: 'Bujur',
                                hintText: '106.12345',
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.deny(
                                    RegExp(r'^[+\-]?[0]{1}[^.]')),
                              ],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                signed: true,
                                decimal: true,
                              ),
                              style: const TextStyle(
                                fontFamily: 'Fantasque',
                              ),
                              validator: (value) {
                                return pointValidate(
                                  value,
                                  message: 'Bujur tidak valid',
                                  limit: 180,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(
                      height: 8,
                    ),
                    ChooseOnMapButton(
                      onPressed: () async {
                        final result = await Navigator.of(context).push<Place>(
                          MaterialPageRoute(
                            builder: (context) => const MapPage(),
                          ),
                        );

                        if (result != null && mounted) {
                          setState(() {
                            pickedLocation = result;
                            _latitudeController.text = result.position.latitude.toStringAsFixed(6);
                            _longitudeController.text = result.position.longitude.toStringAsFixed(6);
                          });
                        }
                      },
                    ),
                    const SizedBox(
                      height: 32,
                    ),
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        filled: true,
                        labelText: 'Catatan (opsional)',
                        hintText: 'Tulis catatan tambahan di sini...',
                        alignLabelWithHint: true,
                        hintStyle: TextStyle(fontWeight: FontWeight.normal),
                      ),
                      style: const TextStyle(
                        fontFamily: 'Fantasque',
                        fontSize: 20,
                      ),
                      keyboardType: TextInputType.multiline,
                      minLines: 1,
                      maxLines: 32,
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                  ],
                ),
              ),
              AddReminderButton(
                buttonText: widget.id != null ? 'Simpan Perubahan' : 'Tambah Pengingat',
                onPressed: () async {
                  if (_titleController.text.isEmpty) {
                    _titleFormKey.currentState!.validate();
                    return;
                  }

                  if (_latitudeController.text.isEmpty ||
                      _longitudeController.text.isEmpty) {
                    _locationFormKey.currentState!.validate();
                    return;
                  }

                  // Pastikan lokasi tujuan adalah hasil dari pickedLocation
                  pickedLocation ??= Place(
                    displayName: 'Lokasi Kustom',
                    position: Point(
                      latitude: double.parse(_latitudeController.text),
                      longitude: double.parse(_longitudeController.text),
                    ),
                    radius: appStates.preferredRadius,
                  );
// When creating the reminder:
                  final destination = Place(
                    displayName: pickedLocation?.displayName ?? 'Lokasi Kustom',
                    position: pickedLocation?.position ?? Point(
                      latitude: double.tryParse(_latitudeController.text) ?? 0.0,
                      longitude: double.tryParse(_longitudeController.text) ?? 0.0,
                    ),
                    radius: appStates.preferredRadius,
                  );

                  if (_radiusController.text.isEmpty) {
                    setState(() {
                      _radiusController.text = destination.radius.toString();
                    });
                  }

                  if (widget.id == null) {
                    Reminder newReminder = Reminder(
                      id: const Uuid().v4(),
                      title: _titleController.text,
                      place: destination,
                      initialDistance: 0.0,
                      isTracking: true,
                      isArrived: false,
                      notes: _notesController.text,
                    );

                    newReminder.traveledDistance(destination.position);
                    appStates.reminderAdd(newReminder);
                  } else {
                    final oldReminder = appStates.reminderRead(id: widget.id)!;
                    final newReminder = oldReminder.copy(
                      title: _titleController.text,
                      place: destination,
                      initialDistance: 0.0,
                      notes: _notesController.text,
                    );

                    newReminder.traveledDistance(destination.position);
                    appStates.reminderUpdate(newReminder);
                  }

                  if (context.mounted) {
                    Navigator.of(context).pop<void>();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
