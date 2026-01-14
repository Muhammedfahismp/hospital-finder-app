import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Returns true if the current user has either `role == 'hospital_admin'`
/// or `hospital_admin == true` in their ID token claims.
Future<bool> hasHospitalAdminClaim() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return false;
  try {
    final res = await user.getIdTokenResult(true);
    final claims = res.claims ?? {};
    final role = claims['role']?.toString();
    final flag = claims['hospital_admin'] == true;
    return role == 'hospital_admin' || flag;
  } catch (_) {
    return false;
  }
}

/// Mirrors the admin claim into Firestore under `users/{uid}/roles.hospital_admin`.
/// This enables profile UIs to read admin status from Firestore if preferred.
Future<void> mirrorAdminClaimToFirestore() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    final res = await user.getIdTokenResult(true);
    final claims = res.claims ?? {};
    final role = claims['role']?.toString();
    final isAdmin = role == 'hospital_admin' || claims['hospital_admin'] == true;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
      {
        'roles': {
          'hospital_admin': isAdmin,
        },
        'email': user.email,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  } catch (_) {
    // Best-effort; ignore failures to avoid blocking login navigation
  }
}