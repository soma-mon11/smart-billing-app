import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Handles safe Firebase initialization across Android, iOS, and Web.
abstract final class FirebaseBootstrap {
  static bool get isInitialized => Firebase.apps.isNotEmpty;

  /// Initializes Firebase if [DefaultFirebaseOptions] has been configured.
  /// Returns `true` when Firebase is active, or `false` if not yet configured.
  static Future<bool> initialize() async {
    if (Firebase.apps.isNotEmpty) return true;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return true;
    } on UnsupportedError catch (e) {
      debugPrint('Firebase not configured yet: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Firebase initialization skipped: $e');
      return false;
    }
  }
}
