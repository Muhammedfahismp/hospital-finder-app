import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreInitializer {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> initializeSampleData() async {
    try {
      final hospitals = [
        {
          'name': 'GreenCare Hospital',
          'description': 'Comprehensive healthcare services with patient-centric approach.',
          'rating': 4.6,
          'services': ['Emergency', 'Diagnostics', 'OPD', 'Cardiology', 'Orthopedics'],
          'latitude': 9.9312,
          'longitude': 76.2673,
          'openNow': true,
          'contactNumber': '+91-484-1234567',
          'address': 'MG Road, Kochi, Kerala',
          'doctors': [
            {
              'id': 'd1',
              'name': 'Dr. Maya Nair',
              'specialty': 'Cardiology',
              'qualifications': 'MD, DM Cardiology',
              'experience': 12,
              'rating': 4.7,
              'slots': [
                DateTime.now().add(const Duration(hours: 2)).toIso8601String(),
                DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
              ]
            },
            {
              'id': 'd2',
              'name': 'Dr. R. Thomas',
              'specialty': 'Orthopedics',
              'qualifications': 'MS Orthopedics',
              'experience': 8,
              'rating': 4.5,
              'slots': [
                DateTime.now().add(const Duration(hours: 3)).toIso8601String(),
                DateTime.now().add(const Duration(hours: 5)).toIso8601String(),
              ]
            }
          ]
        },
        {
          'name': 'City Diagnostic Center',
          'description': 'Advanced diagnostic services for accurate health assessments.',
          'rating': 4.2,
          'services': ['Diagnostics', 'OPD', 'General Medicine'],
          'latitude': 9.9360,
          'longitude': 76.2800,
          'openNow': true,
          'contactNumber': '+91-484-2345678',
          'address': 'Banerji Road, Kochi, Kerala',
          'doctors': [
            {
              'id': 'd3',
              'name': 'Dr. S. Ahmed',
              'specialty': 'General Medicine',
              'qualifications': 'MD General Medicine',
              'experience': 10,
              'rating': 4.3,
              'slots': [
                DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
                DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
              ]
            }
          ]
        }
      ];

      for (var hospital in hospitals) {
        await _firestore.collection('hospitals').add(hospital);
      }

      // Optional: Index hint output
      // print('Consider indexing hospitals.openNow for filtered queries.');
      // print('Sample data initialized successfully!');
    } catch (e) {
      // print('Error initializing data: $e');
      rethrow;
    }
  }
}