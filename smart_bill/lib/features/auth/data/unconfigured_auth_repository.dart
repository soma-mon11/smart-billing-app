import '../domain/auth_exception.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Placeholder implementation used before Firebase Authentication is configured.
/// Explicitly rejects sign-in, registration, and password reset instead of
/// faking authentication success.
class UnconfiguredAuthRepository implements AuthRepository {
  static const String _notConfiguredMessage =
      'Firebase Authentication is not configured yet. '
      'Connect Firebase to enable authentication.';

  @override
  Stream<AuthUser?> authStateChanges() => Stream<AuthUser?>.value(null);

  @override
  AuthUser? get currentUser => null;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    throw const AuthException(
      _notConfiguredMessage,
      code: 'firebase-not-configured',
    );
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    throw const AuthException(
      _notConfiguredMessage,
      code: 'firebase-not-configured',
    );
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    throw const AuthException(
      _notConfiguredMessage,
      code: 'firebase-not-configured',
    );
  }

  @override
  Future<void> signOut() async {}
}
