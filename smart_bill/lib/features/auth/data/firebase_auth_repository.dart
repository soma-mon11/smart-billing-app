import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../../../core/firebase/firestore_store.dart';
import '../../business/domain/business_profile.dart';
import '../domain/auth_exception.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Firebase Authentication implementation of [AuthRepository] that also
/// maintains the user's profile document in the `users` Firestore collection.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required fb_auth.FirebaseAuth firebaseAuth,
    required FirestoreStore store,
  })  : _firebaseAuth = firebaseAuth,
        _store = store;

  final fb_auth.FirebaseAuth _firebaseAuth;
  final FirestoreStore _store;

  static const String _usersCollection = 'users';
  static const String _businessesCollection = 'businesses';

  AuthUser? _mapUser(fb_auth.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map(_mapUser);
  }

  @override
  AuthUser? get currentUser => _mapUser(_firebaseAuth.currentUser);

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Sign in failed. Please try again.');
      }

      // Sync user profile in background so navigation after login is immediate.
      unawaited(_upsertUserProfile(user).catchError((_) {}));
      return _mapUser(user)!;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e), code: e.code);
    }
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Registration failed. Please try again.');
      }

      final trimmedName = fullName.trim();
      if (trimmedName.isNotEmpty) {
        unawaited(user.updateDisplayName(trimmedName).catchError((_) {}));
      }

      // Sync user & default business profile in background for instant navigation.
      unawaited(
        _upsertUserProfile(user, isNewUser: true, fullName: trimmedName)
            .catchError((_) {}),
      );
      unawaited(_ensureDefaultBusiness(user.uid).catchError((_) {}));

      return AuthUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: trimmedName.isNotEmpty ? trimmedName : user.displayName,
      );
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e), code: e.code);
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e), code: e.code);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthException(_friendlyAuthError(e), code: e.code);
    }
  }

  Future<void> _upsertUserProfile(
    fb_auth.User user, {
    bool isNewUser = false,
    String? fullName,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final data = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'displayName': (fullName != null && fullName.isNotEmpty)
          ? fullName
          : user.displayName,
      'updatedAt': nowIso,
      if (isNewUser) 'createdAt': nowIso,
    };
    await _store.setDoc(_usersCollection, user.uid, data, merge: true);
  }

  Future<void> _ensureDefaultBusiness(String uid) async {
    final existing = await _store.getDoc(_businessesCollection, uid);
    if (existing != null) return;
    final defaults = BusinessProfile.defaults();
    await _store.setDoc(_businessesCollection, uid, {
      'userId': uid,
      'businessName': defaults.businessName,
      'address': defaults.address,
      'phone': defaults.phone,
      'email': defaults.email,
      'currencyCode': defaults.currencyCode,
      'taxEnabled': defaults.taxEnabled,
      'taxLabel': defaults.taxLabel,
      'taxRate': defaults.taxRate,
      'invoiceSequence': 1001,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  String _friendlyAuthError(fb_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
