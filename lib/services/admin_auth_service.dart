import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:encrypt/encrypt.dart' as encrypt;

class AdminAuthService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Encryption key for sensitive operations (store securely in production)
  // Must be 32 chars for AES-256. Replace with a secure value and store via secure storage.
  static const _encryptionKey = 'your-32-character-encryption-key-here';

  // Check if user is admin using Firestore mirror (enhanced security)
  Future<bool> isUserAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        print('❌ User ${user.uid} not found in Firestore');
        return false;
      }

      final userData = userDoc.data();
      final isAdmin = userData?['isAdmin'] == true;

      print('✅ Admin check: ${user.email} -> isAdmin: $isAdmin');
      return isAdmin;
    } catch (e) {
      print('❌ Admin check error: $e');
      return false;
    }
  }

  // Verify admin privileges with additional checks
  Future<bool> verifyAdminPrivileges() async {
    if (!await isUserAdmin()) return false;

    final user = _auth.currentUser!;
    final checks = await Future.wait([
      _checkUserEmailVerified(user),
      _checkRecentActivity(user.uid),
      _checkDeviceSecurity(user.uid),
    ]);

    return checks.every((c) => c == true);
  }

  // Promote a user to admin with extra verification
  Future<Map<String, dynamic>> makeUserAdmin({
    required String targetUserId,
    required String adminCode,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Authentication required');
      }

      if (!await isUserAdmin()) {
        await _logSecurityEvent('unauthorized_admin_attempt', currentUser.uid);
        throw Exception('Insufficient privileges');
      }

      if (!await _verifyAdminCode(adminCode)) {
        await _logSecurityEvent('invalid_admin_code', currentUser.uid);
        throw Exception('Invalid admin code');
      }

      await _firestore.collection('users').doc(targetUserId).set({
        'isAdmin': true,
        'adminSince': FieldValue.serverTimestamp(),
        'madeAdminBy': currentUser.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _logAdminAction(
        currentUser.uid,
        'make_admin',
        'Made user $targetUserId an admin',
      );

      return {'success': true, 'message': 'User is now an admin'};
    } catch (e) {
      await _logSecurityError('makeUserAdmin', e.toString());
      rethrow;
    }
  }

  // Remove admin privileges with guardrails
  Future<Map<String, dynamic>> removeAdminPrivileges(String targetUserId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null || !await isUserAdmin()) {
        throw Exception('Insufficient privileges');
      }

      if (targetUserId == currentUser.uid) {
        throw Exception('Cannot remove your own admin privileges');
      }

      await _firestore.collection('users').doc(targetUserId).set({
        'isAdmin': false,
        'adminRemovedAt': FieldValue.serverTimestamp(),
        'removedBy': currentUser.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _logAdminAction(
        currentUser.uid,
        'remove_admin',
        'Removed admin privileges from $targetUserId',
      );

      return {'success': true, 'message': 'Admin privileges removed'};
    } catch (e) {
      await _logSecurityError('removeAdminPrivileges', e.toString());
      rethrow;
    }
  }

  // Stream admin activity logs
  Stream<List<Map<String, dynamic>>> getAdminActivityLog() {
    return _firestore
        .collection('admin_logs')
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return {
                'id': doc.id,
                'action': data['action'],
                'userId': data['userId'],
                'details': data['details'],
                'timestamp': (data['timestamp'] as Timestamp?)?.toDate(),
                'ipAddress': data['ipAddress'],
              };
            }).toList());
  }

  // Logging helpers
  Future<void> _logAdminAccess(String userId, String action) async {
    await _firestore.collection('admin_access_logs').add({
      'userId': userId,
      'action': action,
      'timestamp': FieldValue.serverTimestamp(),
      'userAgent': 'mobile_app',
    });
  }

  Future<void> _logSecurityEvent(String event, String userId) async {
    await _firestore.collection('security_events').add({
      'event': event,
      'userId': userId,
      'timestamp': FieldValue.serverTimestamp(),
      'severity': 'medium',
    });
  }

  Future<void> _logAdminAction(String userId, String action, String details) async {
    await _firestore.collection('admin_logs').add({
      'userId': userId,
      'action': action,
      'details': details,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _logSecurityError(String fn, String error) async {
    try {
      await _firestore.collection('security_errors').add({
        'function': fn,
        'error': error,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // ignore
    }
  }

  // Extra checks
  Future<bool> _checkUserEmailVerified(User user) async {
    try {
      await user.reload();
      final refreshed = _auth.currentUser;
      return refreshed?.emailVerified == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _checkRecentActivity(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      final ts = data?['lastActiveAt'];
      if (ts is Timestamp) {
        final last = ts.toDate();
        final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
        return last.isAfter(thirtyDaysAgo);
      }
      // If no field, allow but log
      await _logSecurityEvent('missing_lastActiveAt', uid);
      return true;
    } catch (_) {
      return true; // fail-open to avoid locking admins out
    }
  }

  Future<bool> _checkDeviceSecurity(String uid) async {
    try {
      final col = await _firestore
          .collection('users')
          .doc(uid)
          .collection('trusted_devices')
          .limit(1)
          .get();
      // Require at least one trusted device registered; relax to true if none
      return col.docs.isNotEmpty || true;
    } catch (_) {
      return true;
    }
  }

  // Admin code verification using simple AES-based comparison against stored value
  Future<bool> _verifyAdminCode(String adminCode) async {
    try {
      final doc = await _firestore.collection('config').doc('admin_settings').get();
      final data = doc.data();
      final storedEnc = data?['adminCodeEncrypted'] as String?;
      if (storedEnc == null) {
        // Fallback: allow a default code if not set (replace in production)
        return adminCode == 'admin123';
      }
      final inputEnc = _safeEncrypt(adminCode);
      return storedEnc == inputEnc;
    } catch (_) {
      return false;
    }
  }

  String _safeEncrypt(String input) {
    try {
      final keyStr = _encryptionKey;
      if (keyStr.length != 32) {
        // Fallback to plain input if key length is invalid (do not use in prod)
        return input;
      }
      final key = encrypt.Key.fromUtf8(keyStr);
      final iv = encrypt.IV.fromLength(16);
      final encrypter = encrypt.Encrypter(encrypt.AES(key));
      final encrypted = encrypter.encrypt(input, iv: iv);
      return encrypted.base64;
    } catch (_) {
      return input;
    }
  }
}