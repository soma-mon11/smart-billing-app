// Placeholder FirebaseOptions generated structure.
// Replace this file by running: `flutterfire configure`
// Do NOT commit real private/service-account credentials to source control.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Run `flutterfire configure` in the project root to populate this file
/// with your Firebase project's Android, iOS, and Web configuration.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDHCriYbcuF5uy_m_YXCfA-7LJaL2ivcvk',
    appId: '1:122876918351:web:a8a6a7dbee60981f43483a',
    messagingSenderId: '122876918351',
    projectId: 'smartbill-8a0c5',
    authDomain: 'smartbill-8a0c5.firebaseapp.com',
    databaseURL: 'https://smartbill-8a0c5-default-rtdb.firebaseio.com',
    storageBucket: 'smartbill-8a0c5.firebasestorage.app',
    measurementId: 'G-M2KD7C8QR7',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDhR_FoUuRNE1WY0Cvqr_ELTr4RyDNfyJ8',
    appId: '1:122876918351:ios:40eb36ba0a2266ab43483a',
    messagingSenderId: '122876918351',
    projectId: 'smartbill-8a0c5',
    databaseURL: 'https://smartbill-8a0c5-default-rtdb.firebaseio.com',
    storageBucket: 'smartbill-8a0c5.firebasestorage.app',
    iosBundleId: 'com.example.smartBill',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA2oWYF63L5Z1w7T8qUPT9qkmNNEy4JyNM',
    appId: '1:122876918351:android:c0ff5fb7d00f9f5543483a',
    messagingSenderId: '122876918351',
    projectId: 'smartbill-8a0c5',
    databaseURL: 'https://smartbill-8a0c5-default-rtdb.firebaseio.com',
    storageBucket: 'smartbill-8a0c5.firebasestorage.app',
  );
}
