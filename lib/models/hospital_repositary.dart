import 'package:hospital_finding/models/hospital_model.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

abstract class HospitalRepository {
  Future<List<Hospital>> fetchNearby({
    required double lat,
    required double lng,
    String? specialty,
    bool? openNow,
    double? maxKm,
  });

  Future<void> bookAppointment({
    required String userId,
    required String hospitalId,
    required String doctorId,
    required DateTime slot,
  });
}

class MockHospitalRepository implements HospitalRepository {
  const MockHospitalRepository();

  @override
  Future<List<Hospital>> fetchNearby({
    required double lat,
    required double lng,
    String? specialty,
    bool? openNow,
    double? maxKm,
  }) async {
    await Future.delayed(const Duration(milliseconds: 450));

    final demoSlots = [
      DateTime.now().add(const Duration(hours: 2)),
      DateTime.now().add(const Duration(hours: 3)),
      DateTime.now().add(const Duration(hours: 5)),
    ];

    final all = <Hospital>[
      Hospital(
        id: 'h1',
        name: 'GreenCare Hospital',
        description:
            "Comprehensive healthcare services with a patient-centric approach.",
        rating: 4.6,
        services: const ['Emergency', 'Diagnostics', 'OPD'],
        doctors: const [
          Doctor(
            id: 'd1',
            name: 'Dr. Maya Nair',
            specialty: 'Cardiology',
            slots: [],
          ),
          Doctor(
            id: 'd2',
            name: 'Dr. R. Thomas',
            specialty: 'Orthopedics',
            slots: [],
          ),
        ],
        distanceKm: 1.2,
        openNow: true,
        latitude: 9.9312, // Kochi vicinity
        longitude: 76.2673,
      ),
      Hospital(
        id: 'h2',
        name: 'City Diagnostic Center',
        description:
            "Advanced diagnostic services for accurate health assessments.",
        rating: 4.2,
        services: const ['Diagnostics', 'OPD'],
        doctors: const [
          Doctor(
            id: 'd3',
            name: 'Dr. S. Ahmed',
            specialty: 'General Medicine',
            slots: [],
          ),
        ],
        distanceKm: 3.8,
        openNow: true,
        latitude: 9.9360, // near Kochi
        longitude: 76.2800,
      ),
      Hospital(
        id: 'h3',
        name: 'Sunrise Multispeciality',
        description:
            "A multispeciality hospital offering a wide range of medical services.",
        rating: 4.0,
        services: const ['Emergency', 'OPD'],
        doctors: [
          Doctor(
            id: 'd4',
            name: 'Dr. Anita Pillai',
            specialty: 'Pediatrics',
            slots: demoSlots,
          ),
          Doctor(
            id: 'd5',
            name: 'Dr. Vivek Menon',
            specialty: 'Cardiology',
            slots: demoSlots,
          ),
        ],
        distanceKm: 6.5,
        openNow: false,
        latitude: 9.9250, // near Kochi
        longitude: 76.2600,
      ),
    ];
    // Compute distance from provided lat/lng to each hospital
    final distance = ll.Distance();
    final enriched = all.map((h) {
      final km = distance.as(
        ll.LengthUnit.Kilometer,
        ll.LatLng(lat, lng),
        ll.LatLng(h.latitude, h.longitude),
      );
      return Hospital(
        id: h.id,
        name: h.name,
        description: h.description,
        rating: h.rating,
        services: h.services,
        doctors: h.doctors,
        distanceKm: km,
        openNow: h.openNow,
        latitude: h.latitude,
        longitude: h.longitude,
      );
    }).toList();

    // Apply filters based on provided parameters
    Iterable<Hospital> filtered = enriched;
    if (specialty != null && specialty.trim().isNotEmpty) {
      final q = specialty.toLowerCase().trim();
      filtered = filtered.where(
        (h) =>
            h.services.any((s) => s.toLowerCase().contains(q)) ||
            h.doctors.any((d) => d.specialty.toLowerCase().contains(q)),
      );
    }

    if (openNow != null) {
      filtered = filtered.where((h) => h.openNow == openNow);
    }

    if (maxKm != null) {
      filtered = filtered.where((h) => h.distanceKm <= maxKm);
    }

    final slots = [
      DateTime.now().add(const Duration(hours: 2)),
      DateTime.now().add(const Duration(hours: 4)),
      DateTime.now().add(const Duration(hours: 6)),
    ];

    return filtered
        .map(
          (h) => Hospital(
            id: h.id,
            name: h.name,
            description: h.description,
            rating: h.rating,
            services: h.services,
            distanceKm: h.distanceKm,
            openNow: h.openNow,
            latitude: h.latitude,
            longitude: h.longitude,
            doctors:
                h.doctors
                    .map(
                      (d) => Doctor(
                        id: d.id,
                        name: d.name,
                        specialty: d.specialty,
                        slots: slots,
                      ),
                    )
                    .toList(),
          ),
        )
        .toList();
  }

  @override
  Future<void> bookAppointment({
    required String userId,
    required String hospitalId,
    required String doctorId,
    required DateTime slot,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    // Simulate success; throw on rare case for demo
    if (doctorId == 'dX') throw Exception('Doctor not available');
  }
}

class FirestoreHospitalRepository implements HospitalRepository {
  const FirestoreHospitalRepository();

  @override
  Future<List<Hospital>> fetchNearby({
    required double lat,
    required double lng,
    String? specialty,
    bool? openNow,
    double? maxKm,
  }) async {
    Query query = FirebaseFirestore.instance.collection('hospitals');

    if (openNow != null) {
      query = query.where('openNow', isEqualTo: openNow);
    }

    final snapshot = await query.get();
    final docs = snapshot.docs;

    final distance = ll.Distance();

    List<Hospital> hospitals = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final latitude = (data['latitude'] ?? 0).toDouble();
      final longitude = (data['longitude'] ?? 0).toDouble();
      final km = distance.as(
        ll.LengthUnit.Kilometer,
        ll.LatLng(lat, lng),
        ll.LatLng(latitude, longitude),
      );

      final List<dynamic> servicesRaw = (data['services'] ?? []);
      final services = servicesRaw.map((e) => e.toString()).toList();

      final List<dynamic> doctorsRaw = (data['doctors'] ?? []);
      final doctors = doctorsRaw.map((d) {
        final m = (d as Map<String, dynamic>);
        final List<dynamic> slotsRaw = (m['slots'] ?? []);
        final slots = slotsRaw.map((s) {
          if (s is Timestamp) return s.toDate();
          if (s is String) return DateTime.tryParse(s) ?? DateTime.now();
          return DateTime.now();
        }).toList();
        return Doctor(
          id: m['id']?.toString() ?? '',
          name: m['name']?.toString() ?? '',
          specialty: m['specialty']?.toString() ?? '',
          slots: slots,
        );
      }).toList();

      return Hospital(
        id: doc.id,
        name: (data['name'] ?? '').toString(),
        description: (data['description'] ?? '').toString(),
        rating: ((data['rating'] ?? 0) as num).toDouble(),
        services: services,
        doctors: doctors,
        distanceKm: km,
        openNow: (data['openNow'] ?? false) == true,
        latitude: latitude,
        longitude: longitude,
      );
    }).toList();

    // Apply specialty and distance filters client-side
    if (specialty != null && specialty.trim().isNotEmpty) {
      final q = specialty.toLowerCase().trim();
      hospitals = hospitals.where((h) {
        final serviceMatch = h.services.any((s) => s.toLowerCase().contains(q));
        final doctorMatch = h.doctors.any((d) => d.specialty.toLowerCase().contains(q));
        return serviceMatch || doctorMatch;
      }).toList();
    }

    if (maxKm != null) {
      hospitals = hospitals.where((h) => h.distanceKm <= maxKm).toList();
    }

    return hospitals;
  }

  @override
  Future<void> bookAppointment({
    required String userId,
    required String hospitalId,
    required String doctorId,
    required DateTime slot,
  }) async {
    // Prefer Cloud Function to enforce double-booking prevention
    final functions = FirebaseFunctions.instance;
    final callable = functions.httpsCallable('bookAppointment');
    try {
      await callable.call({
        'hospitalId': hospitalId,
        'doctorId': doctorId,
        'slot': slot.toIso8601String(),
      });
    } on FirebaseFunctionsException catch (e) {
      // If the function indicates the slot is already booked, propagate that error
      if (e.code == 'already-exists') {
        rethrow;
      }
      // For other callable failures (e.g., not deployed, unavailable, permission issues),
      // attempt a safe fallback write that still respects security rules.
      try {
        await FirebaseFirestore.instance.collection('appointments').add({
          'userId': userId,
          'hospitalId': hospitalId,
          'doctorId': doctorId,
          'slot': Timestamp.fromDate(slot),
          'status': 'booked',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (writeErr) {
        // If fallback also fails, surface the original callable error for clarity
        throw e;
      }
    } catch (_) {
      // Fallback to direct write if functions SDK throws non-FirebaseFunctionsException errors
      await FirebaseFirestore.instance.collection('appointments').add({
        'userId': userId,
        'hospitalId': hospitalId,
        'doctorId': doctorId,
        'slot': Timestamp.fromDate(slot),
        'status': 'booked',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
