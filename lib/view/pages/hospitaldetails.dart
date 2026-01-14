import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_finding/controller/appointment_controler.dart';
import 'package:hospital_finding/models/hospital_model.dart';
import 'package:hospital_finding/models/simplevalue_object.dart';
import 'package:hospital_finding/view/pages/map_screen.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;


class HospitalDetailScreen extends ConsumerWidget {
  final Hospital hospital;

  const HospitalDetailScreen({super.key, required this.hospital});

  String _fmtTime(DateTime dt) {
    return "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
  }

  void _showBookingSheet(
    BuildContext context,
    WidgetRef ref,
    Hospital h,
    Doctor d,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        DateTime? selected = d.slots.isNotEmpty ? d.slots.first : null;
        return StatefulBuilder(
          builder: (ctx, setState) {
            final bottomPad = MediaQuery.of(ctx).viewInsets.bottom + 16;
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: bottomPad,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book with ${d.name}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<DateTime>(
                      initialValue: selected,
                      items:
                          d.slots
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(_fmtTime(s)),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => selected = v),
                      decoration: const InputDecoration(
                        labelText: 'Select time',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Consumer(
                      builder: (context, ref, _) {
                        final state = ref.watch(appointmentControllerProvider);
                        return SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed:
                                selected == null || state.isLoading
                                    ? null
                                    : () async {
                                      await ref
                                          .read(
                                            appointmentControllerProvider
                                                .notifier,
                                          )
                                          .book(
                                            hospitalId: h.id,
                                            doctorId: d.id,
                                            slot: selected!,
                                          );
                                      if (!context.mounted) {
                                        return;
                                      }
                                      final s = ref.read(
                                        appointmentControllerProvider,
                                      );
                                      if (s.hasError) {
                                        final msg = s.error is String
                                            ? (s.error as String)
                                            : 'Booking failed. Please try again.';
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(content: Text(msg)));
                                      } else {
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Appointment booked successfully',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                            child:
                                state.isLoading
                                    ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : const Text('Confirm Booking'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openDirections(BuildContext context) async {
    final lat = hospital.latitude;
    final lng = hospital.longitude;
    Uri uri;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      uri = Uri.parse('http://maps.apple.com/?daddr=$lat,$lng');
    } else {
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
      );
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LatLng hospitalLocation = LatLng(
      hospital.latitude,
      hospital.longitude,
    );
    final userLoc = ref.watch(userLocationProvider);

    return Scaffold(
      appBar: AppBar(title: Text(hospital.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: hospitalLocation,
                      initialZoom: 14,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: hospitalLocation,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.local_hospital,
                              color: Colors.red,
                              size: 32,
                            ),
                          ),
                          if (userLoc != null)
                            Marker(
                              point: LatLng(userLoc.lat, userLoc.lng),
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.my_location,
                                color: Colors.blue,
                                size: 28,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        elevation: 2,
                        minimumSize: const Size(0, 0),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MapScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_full, size: 18),
                      label: const Text(
                        'Open Map',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _openDirections(context),
                icon: const Icon(Icons.directions),
                label: const Text('Directions'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(hospital.description, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          const Text(
            'Doctors',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          ...hospital.doctors.map(
            (d) => ListTile(
              title: Text(d.name),
              subtitle: Text(d.specialty),
              trailing: IconButton(
                icon: const Icon(Icons.calendar_month),
                onPressed: () => _showBookingSheet(context, ref, hospital, d),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
