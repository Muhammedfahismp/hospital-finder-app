import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:hospital_finding/services/user_service.dart';

class AdminInitializer {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final UserService _userService = UserService();

  // Make current user an admin
  static Future<void> makeCurrentUserAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('❌ No user logged in');
        return;
      }

      // First ensure user exists in Firestore
      final exists = await _userService.userExistsInFirestore(user.uid);
      if (!exists) {
        await _userService.syncUserToFirestore(user);
      }

      // Then make them admin
      await _firestore.collection('users').doc(user.uid).update({
        'isAdmin': true,
        'adminSince': FieldValue.serverTimestamp(),
        'madeAdminBy': 'system_initializer',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ User ${user.email} is now an admin');
    } catch (e) {
      print('❌ Error making user admin: $e');
    }
  }

  // Create a test admin user (run this once)
  static Future<void> createTestAdmin() async {
    try {
      // Create user in Authentication
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: 'admin@hospitra.com',
        password: 'Admin123!',
      );

      // Sync to Firestore as admin
      await _userService.syncUserToFirestore(userCredential.user!, name: 'System Administrator');
      
      await _firestore.collection('users').doc(userCredential.user!.uid).update({
        'isAdmin': true,
        'adminSince': FieldValue.serverTimestamp(),
        'madeAdminBy': 'system',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Test admin created: admin@hospitra.com / Admin123!');
    } catch (e) {
      print('❌ Error creating test admin: $e');
    }
  }

  // Check if current user is admin
  static Future<bool> isCurrentUserAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      return userDoc.exists && (userDoc.data()?['isAdmin'] == true);
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  // Get all admin users
  static Future<List<Map<String, dynamic>>> getAdmins() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('isAdmin', isEqualTo: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'email': data['email'],
          'name': data['name'],
          'adminSince': (data['adminSince'] as Timestamp?)?.toDate(),
        };
      }).toList();
    } catch (e) {
      print('Error getting admins: $e');
      return [];
    }
  }

  // Securely toggle admin using Cloud Function (requires caller to have admin claim)
  static Future<void> toggleUserAdminViaFunction({
    required String targetUid,
    required bool isAdmin,
  }) async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('toggleUserAdmin');
      final result = await callable.call({
        'targetUid': targetUid,
        'isAdmin': isAdmin,
      });
      final data = result.data;
      print('✅ toggleUserAdmin result: $data');
    } on FirebaseFunctionsException catch (e) {
      print('❌ toggleUserAdmin failed: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      print('❌ toggleUserAdmin unexpected error: $e');
      rethrow;
    }
  }
}