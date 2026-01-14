import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      // Replace with your real Web config values from Firebase Console
      return const FirebaseOptions(
        apiKey: 'your-web-api-key-from-firebase',
        appId: 'your-web-app-id-from-firebase',
        messagingSenderId: '935180958391',
        projectId: 'hospital-finding-b97ec',
        authDomain: 'hospital-finding-b97ec.firebaseapp.com',
        storageBucket: 'hospital-finding-b97ec.firebasestorage.app',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // Android values (from android/app/google-services.json)
        return const FirebaseOptions(
          apiKey: 'AIzaSyDV-yw1zfCiwBvmiqy9CBVaFKek_dNi-p4',
          appId: '1:935180958391:android:cd47fb32b00132636f2b32',
          messagingSenderId: '935180958391',
          projectId: 'hospital-finding-b97ec',
          storageBucket: 'hospital-finding-b97ec.firebasestorage.app',
        );
      case TargetPlatform.iOS:
        // Replace with your real iOS config values if/when adding iOS
        return const FirebaseOptions(
          apiKey: 'your-ios-api-key',
          appId: 'your-ios-app-id',
          messagingSenderId: '935180958391',
          projectId: 'hospital-finding-b97ec',
          storageBucket: 'hospital-finding-b97ec.firebasestorage.app',
          iosBundleId: 'com.yourcompany.hospitalFinding',
        );
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError('DefaultFirebaseOptions not configured');
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not configured for this platform.');
    }
  }
}