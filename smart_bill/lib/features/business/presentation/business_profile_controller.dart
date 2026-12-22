import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/firebase/firestore_store.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/firestore_business_repository.dart';
import '../data/in_memory_business_repository.dart';
import '../domain/business_profile.dart';
import '../domain/business_repository.dart';

/// Provides the active [BusinessRepository].
/// Uses [FirestoreBusinessRepository] when Firebase is initialized, otherwise
/// falls back to [InMemoryBusinessRepository].
final businessRepositoryProvider = Provider<BusinessRepository>((ref) {
  if (FirebaseBootstrap.isInitialized) {
    final uid = ref.watch(authControllerProvider.select((s) => s.user?.uid));
    return FirestoreBusinessRepository(
      store: CloudFirestoreStore(FirebaseFirestore.instance),
      userId: uid,
    );
  }
  return InMemoryBusinessRepository();
});

/// State for loading and saving the business profile.
class BusinessProfileState {
  const BusinessProfileState({
    required this.profile,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
  });

  final BusinessProfile profile;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;

  BusinessProfileState copyWith({
    BusinessProfile? profile,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return BusinessProfileState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Manages business profile loading, updates, and persistence.
class BusinessProfileController extends Notifier<BusinessProfileState> {
  @override
  BusinessProfileState build() {
    ref.watch(businessRepositoryProvider);
    Future.microtask(loadProfile);
    return BusinessProfileState(
      profile: BusinessProfile.defaults(),
      isLoading: true,
    );
  }

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await ref.read(businessRepositoryProvider).getProfile();
      state = state.copyWith(profile: profile, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load business profile.',
      );
    }
  }

  Future<bool> saveProfile(BusinessProfile updated) async {
    state = state.copyWith(
      isSaving: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final saved =
          await ref.read(businessRepositoryProvider).saveProfile(updated);
      state = state.copyWith(
        profile: saved,
        isSaving: false,
        successMessage: 'Business profile saved.',
      );
      return true;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Failed to save business profile. Please try again.',
      );
      return false;
    }
  }

  Future<void> updateCurrency(String currencyCode) async {
    await saveProfile(state.profile.copyWith(currencyCode: currencyCode));
  }

  Future<void> updateTaxSettings({
    required bool taxEnabled,
    required String taxLabel,
    required double taxRate,
  }) async {
    await saveProfile(
      state.profile.copyWith(
        taxEnabled: taxEnabled,
        taxLabel: taxLabel,
        taxRate: taxRate,
      ),
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }
}

final businessProfileControllerProvider =
    NotifierProvider<BusinessProfileController, BusinessProfileState>(
  BusinessProfileController.new,
);
