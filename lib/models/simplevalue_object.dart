// ignore_for_file: depend_on_referenced_packages

import 'package:hospital_finding/models/hospital_model.dart';
import 'package:hospital_finding/models/hospital_repositary.dart';
import 'package:riverpod/riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LatLngSimple {
  final double lat;
  final double lng;
  const LatLngSimple(this.lat, this.lng);
}

final repoProvider = Provider<HospitalRepository>(
  (ref) => const FirestoreHospitalRepository(),
);
final authUserIdProvider = Provider<String?>((ref) => FirebaseAuth.instance.currentUser?.uid);
final userLocationProvider = StateProvider<LatLngSimple?>(
  (ref) => const LatLngSimple(10.015, 76.355),
);

// Ensure we only request location once per app session
final locationInitOnceProvider = StateProvider<bool>((ref) => false);

final specialtyFilterProvider = StateProvider<String?>((ref) => null);
final openNowFilterProvider = StateProvider<bool?>((ref) => null);
final distanceFilterProvider = StateProvider<double>((ref) => 10);

final hospitalsProvider = FutureProvider.autoDispose<List<Hospital>>((
  ref,
) async {
  final repo = ref.read(repoProvider);
  final loc = ref.watch(userLocationProvider);
  final specialty = ref.watch(specialtyFilterProvider);
  final openNow = ref.watch(openNowFilterProvider);
  final maxKm = ref.watch(distanceFilterProvider);

  final l = loc;
  if (l == null) return [];
  return repo.fetchNearby(
    lat: l.lat,
    lng: l.lng,
    specialty: specialty,
    openNow: openNow,
    maxKm: maxKm,
  );
});

final selectedHospitalProvider = StateProvider<Hospital?>((ref) => null);
