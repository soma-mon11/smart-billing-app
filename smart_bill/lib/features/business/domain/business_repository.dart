import 'business_profile.dart';

/// Persistence contract for business profile and billing configuration.
/// Ready to be backed by Cloud Firestore in a later phase.
abstract interface class BusinessRepository {
  Future<BusinessProfile> getProfile();

  Future<BusinessProfile> saveProfile(BusinessProfile profile);
}
