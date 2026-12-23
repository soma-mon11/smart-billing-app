import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/firebase/firestore_store.dart';
import '../data/firebase_auth_repository.dart';
import '../data/unconfigured_auth_repository.dart';
import '../domain/auth_exception.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Provides the active [AuthRepository] implementation.
/// Uses [FirebaseAuthRepository] when Firebase is initialized, otherwise
/// falls back to [UnconfiguredAuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (FirebaseBootstrap.isInitialized) {
    return FirebaseAuthRepository(
      firebaseAuth: fb_auth.FirebaseAuth.instance,
      store: CloudFirestoreStore(FirebaseFirestore.instance),
    );
  }
  return UnconfiguredAuthRepository();
});

/// Emits authentication state updates from [AuthRepository].
final authStateChangesProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// Immutable UI state for authentication actions.
class AuthState {
  const AuthState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
    this.user,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;
  final AuthUser? user;

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
    AuthUser? user,
    bool clearError = false,
    bool clearSuccess = false,
    bool clearUser = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
      user: clearUser ? null : (user ?? this.user),
    );
  }
}

/// Manages authentication actions, loading state, and user-facing messages.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repo = ref.watch(authRepositoryProvider);
    ref.listen<AsyncValue<AuthUser?>>(authStateChangesProvider, (_, next) {
      next.whenData((user) {
        if (state.user?.uid != user?.uid) {
          state = state.copyWith(
            user: user,
            clearUser: user == null,
          );
        }
      });
    });
    return AuthState(user: repo.currentUser);
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final user = await ref
          .read(authRepositoryProvider)
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      state = state.copyWith(
        isLoading: false,
        user: user,
        successMessage: 'Signed in successfully.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign in right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final user = await ref
          .read(authRepositoryProvider)
          .registerWithEmailAndPassword(
            fullName: fullName.trim(),
            email: email.trim(),
            password: password,
          );
      state = state.copyWith(
        isLoading: false,
        user: user,
        successMessage: 'Account created successfully.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to create account right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> sendPasswordReset({required String email}) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordResetEmail(email: email.trim());
      state = state.copyWith(
        isLoading: false,
        successMessage:
            'Password reset instructions sent to ${email.trim()}.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to send reset email right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> signOut() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      await ref.read(authRepositoryProvider).signOut();
      state = state.copyWith(
        isLoading: false,
        clearUser: true,
        successMessage: 'You have been signed out.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign out right now. Please try again.',
      );
      return false;
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
