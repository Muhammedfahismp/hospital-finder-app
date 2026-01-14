import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_finding/models/hospital_model.dart';
import 'package:hospital_finding/models/simplevalue_object.dart';
import 'package:hospital_finding/view/pages/hospitaldetails.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  Widget build(BuildContext context) {
    Future<void> openDirectionsTo(double lat, double lng) async {
      Uri uri;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        uri = Uri.parse('http://maps.apple.com/?daddr=$lat,$lng');
      } else {
        uri = Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
      }
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    final userLoc = ref.watch(userLocationProvider);
    final hospitalsAsync = ref.watch(hospitalsProvider);
    final fallbackCenter = const LatLng(9.9312, 76.2673); // Kochi
    final center = userLoc != null
        ? LatLng(userLoc.lat, userLoc.lng)
        : fallbackCenter;
    return Scaffold(
      appBar: AppBar(title: const Text("Map")),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 14,
            ),
            children: [
          TileLayer(
            urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
          ),
          MarkerLayer(
            markers: [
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
                )
              else
                Marker(
                  point: fallbackCenter,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_pin,
                    color: Colors.red,
                    size: 32,
                  ),
                ),
            ],
          ),
          hospitalsAsync.when(
            data: (hospitals) {
              // Highlight nearest hospital by distanceKm
              Hospital? nearest;
              if (hospitals.isNotEmpty) {
                nearest = hospitals.reduce(
                  (a, b) => a.distanceKm <= b.distanceKm ? a : b,
                );
              }
              final markers = hospitals
                  .map(
                    (h) => Marker(
                      point: LatLng(h.latitude, h.longitude),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            showDragHandle: true,
                            builder: (ctx) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.info),
                                    title: Text(h.name),
                                    subtitle: const Text('View details'),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => HospitalDetailScreen(
                                            hospital: h,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.directions),
                                    title: const Text('Directions'),
                                    onTap: () async {
                                      Navigator.pop(ctx);
                                      await openDirectionsTo(
                                          h.latitude, h.longitude);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: Icon(
                          Icons.local_hospital,
                          color: h.id == nearest?.id
                              ? Colors.orangeAccent
                              : Colors.green,
                          size: h.id == nearest?.id ? 40 : 34,
                        ),
                      ),
                    ),
                  )
                  .toList();
              return MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxClusterRadius: 60,
                  disableClusteringAtZoom: 16,
                  size: const Size(40, 40),
                  markers: markers,
                  builder: (context, cluster) => Container(
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      cluster.length.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, st) => const SizedBox.shrink(),
          ),
          hospitalsAsync.when(
            data: (hospitals) {
              if (userLoc == null || hospitals.isEmpty) {
                return const SizedBox.shrink();
              }
              final nearest = hospitals.reduce(
                (a, b) => a.distanceKm <= b.distanceKm ? a : b,
              );
              return PolylineLayer(
                polylines: [
                  Polyline(
                    points: [
                      LatLng(userLoc.lat, userLoc.lng),
                      LatLng(nearest.latitude, nearest.longitude),
                    ],
                    strokeWidth: 4,
                    color: Colors.orangeAccent,
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, st) => const SizedBox.shrink(),
          ),
            ],
          ),
          hospitalsAsync.when(
            data: (hospitals) {
              if (hospitals.isEmpty) return const SizedBox.shrink();
              final nearest = hospitals.reduce((a, b) =>
                  a.distanceKm <= b.distanceKm ? a : b);
              return Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nearest hospital',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.local_hospital,
                                color: Colors.orangeAccent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${nearest.name} • ${nearest.distanceKm.toStringAsFixed(1)} km',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              icon: const Icon(Icons.center_focus_strong),
                              label: const Text('Center'),
                              onPressed: () {
                                _mapController.move(
                                  LatLng(nearest.latitude, nearest.longitude),
                                  15,
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              icon: const Icon(Icons.directions),
                              label: const Text('Directions'),
                              onPressed: () async {
                                await openDirectionsTo(
                                  nearest.latitude,
                                  nearest.longitude,
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              icon: const Icon(Icons.info_outline),
                              label: const Text('Details'),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => HospitalDetailScreen(
                                      hospital: nearest,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, st) => const SizedBox.shrink(),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black87,
                elevation: 2,
              ),
              icon: const Icon(Icons.filter_list),
              label: const Text('Filters'),
              onPressed: () {
                final specialty = ref.read(specialtyFilterProvider) ?? '';
                final openNow = ref.read(openNowFilterProvider);
                final radius = ref.read(distanceFilterProvider);
                final specController = TextEditingController(text: specialty);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (ctx) {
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
                          children: [
                            TextField(
                              controller: specController,
                              decoration: const InputDecoration(
                                labelText: 'Specialty',
                                prefixIcon: Icon(Icons.search),
                              ),
                            ),
                            SwitchListTile(
                              title: const Text('Open now'),
                              value: openNow ?? false,
                              onChanged: (v) {
                                ref.read(openNowFilterProvider.notifier).state = v;
                              },
                            ),
                            Row(
                              children: [
                                const Text('Radius (km)'),
                                Expanded(
                                  child: Slider(
                                    value: radius,
                                    min: 1,
                                    max: 50,
                                    divisions: 49,
                                    label: radius.toStringAsFixed(0),
                                    onChanged: (v) {
                                      ref.read(distanceFilterProvider.notifier).state = v;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                  },
                                  child: const Text('Cancel'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () {
                                    ref.read(specialtyFilterProvider.notifier).state =
                                        specController.text.trim().isEmpty
                                            ? null
                                            : specController.text.trim();
                                    Navigator.pop(ctx);
                                  },
                                  child: const Text('Apply'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Nearest hospital quick actions panel overlay
      // Added as a sibling in the Stack for actions
      // Positioned within Stack using hospitalsAsync
      // The overlay provides Center, Directions, and Details shortcuts
      // for the nearest hospital.
      // NOTE: This sits above the map content.
      //
      // The following block inserts the overlay by reusing hospitalsAsync.
      //
      // Keep FloatingActionButton as-is.
      //
      // Overlay is added below via Stack children.
      // (Implementation below after FlutterMap block)
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.my_location),
        label: const Text('My location'),
        onPressed: () {
          final target = userLoc != null
              ? LatLng(userLoc.lat, userLoc.lng)
              : fallbackCenter;
          _mapController.move(target, 14);
          if (userLoc == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Using fallback location (no permission or no fix).'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      ),
    );
  }
}
