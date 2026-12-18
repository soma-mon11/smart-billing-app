import '../domain/business_profile.dart';
import '../domain/business_repository.dart';

/// Local in-memory implementation of [BusinessRepository] for development
/// prior to Cloud Firestore integration.
class InMemoryBusinessRepository implements BusinessRepository {
  BusinessProfile _profile = BusinessProfile.defaults();

  @override
  Future<BusinessProfile> getProfile() async => _profile;

  @override
  Future<BusinessProfile> saveProfile(BusinessProfile profile) async {
    _profile = profile;
    return _profile;
  }
}
