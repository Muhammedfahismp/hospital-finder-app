import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hospital_finding/models/simplevalue_object.dart';
import 'package:hospital_finding/view/pages/hospitaldetails.dart';
import 'package:hospital_finding/view/pages/admin_login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize location once after first frame to avoid state changes during build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return; // guard before any ref usage
      final initialized = ref.read(locationInitOnceProvider);
      if (!initialized) {
        await _ensureLocation();
        if (!mounted) return;
        ref.read(locationInitOnceProvider.notifier).state = true;
        ref.invalidate(hospitalsProvider);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxKm = ref.watch(distanceFilterProvider);
    final hospitalsAsync = ref.watch(hospitalsProvider);

  return Scaffold(
      appBar: AppBar(
        title: const Text('Hospitals'),
        actions: [
          IconButton(
            tooltip: 'Admin',
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminLoginScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Check Firebase',
            icon: const Icon(Icons.cloud_done),
            onPressed: () async {
              final user = FirebaseAuth.instance.currentUser;
              final authStatus = user == null
                  ? 'Auth: signed out'
                  : 'Auth: ${user.uid}';
              try {
                await FirebaseFirestore.instance
                    .collection('hospitals')
                    .limit(1)
                    .get();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Firestore: read OK • $authStatus')),
                );
              } catch (e) {
                String msg = 'Firestore error';
                if (e is FirebaseException) {
                  msg = 'Firestore: ${e.code} • ${e.message ?? ''}';
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$msg • $authStatus')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Use my location',
            icon: const Icon(Icons.my_location),
            onPressed: () async {
              await _ensureLocation();
              if (!mounted) return;
              ref.invalidate(hospitalsProvider);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Location refreshed'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Row(
            children: [
              const Text('Distance (km):'),
              Expanded(
                child: Slider(
                  min: 1,
                  max: 25,
                  divisions: 24,
                  label: maxKm.toStringAsFixed(0),
                  value: maxKm,
                  onChanged: (v) =>
                      ref.read(distanceFilterProvider.notifier).state = v,
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(maxKm.toStringAsFixed(0)),
              ),
            ],
          ),
          const Divider(height: 0),
          
          
          Expanded(
            child: hospitalsAsync.when(
              data: (hospitals) {
                // if (hospitals.isEmpty) {
                //   return const Center(
                //       child: Text('No hospitals found for current filters.'));
                // }
                return ListView.builder(
                  itemCount: hospitals.length,
                  itemBuilder: (context, i) {
                    final h = hospitals[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                            child: Text(h.rating.toStringAsFixed(1))),
                        title: Text(h.name),
                        subtitle: Text(
                          'Services: ${h.services.join(', ')}\n'
                          '${h.distanceKm.toStringAsFixed(1)} km • '
                          '${h.openNow ? 'Open now' : 'Closed'}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          ref.read(selectedHospitalProvider.notifier).state = h;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  HospitalDetailScreen(hospital: h),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) {
                final isPermissionDenied =
                    e is FirebaseException && e.code == 'permission-denied';
                if (isPermissionDenied) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock, size: 64, color: Colors.redAccent),
                        const SizedBox(height: 12),
                        const Text(
                          'Permission denied reading hospitals',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Update Firestore rules to allow reads (or sign in), then retry.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () {
                            ref.invalidate(hospitalsProvider);
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                return Center(child: Text('Error: $e'));
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _ensureLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      if (!mounted) return;
      ref.read(userLocationProvider.notifier).state =
          LatLngSimple(pos.latitude, pos.longitude);
    } catch (_) {
      // Silently ignore errors (e.g., web or simulator without permissions)
    }
  }
}
