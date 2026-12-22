import 'dart:convert';
import 'dart:typed_data';

import '../../../core/firebase/firestore_store.dart';
import '../domain/business_profile.dart';
import '../domain/business_repository.dart';

/// Cloud Firestore implementation of [BusinessRepository] scoped to [userId].
class FirestoreBusinessRepository implements BusinessRepository {
  FirestoreBusinessRepository({
    required FirestoreStore store,
    required this.userId,
  }) : _store = store;

  final FirestoreStore _store;
  final String? userId;

  static const String _collection = 'businesses';

  @override
  Future<BusinessProfile> getProfile() async {
    final uid = userId;
    if (uid == null || uid.isEmpty) {
      return BusinessProfile.defaults();
    }

    final data = await _store.getDoc(_collection, uid);
    if (data == null) {
      return BusinessProfile.defaults();
    }
    if (data['userId'] != null && data['userId'] != uid) {
      throw StateError('Unauthorized access to business profile.');
    }

    final defaults = BusinessProfile.defaults();
    final logoBase64 = data['logoBase64'] as String?;
    Uint8List? logoBytes;
    if (logoBase64 != null && logoBase64.isNotEmpty) {
      try {
        logoBytes = base64Decode(logoBase64);
      } catch (_) {
        logoBytes = null;
      }
    }

    return BusinessProfile(
      businessName: (data['businessName'] as String?) ?? defaults.businessName,
      address: (data['address'] as String?) ?? defaults.address,
      phone: (data['phone'] as String?) ?? defaults.phone,
      email: (data['email'] as String?) ?? defaults.email,
      currencyCode: (data['currencyCode'] as String?) ?? defaults.currencyCode,
      taxEnabled: (data['taxEnabled'] as bool?) ?? defaults.taxEnabled,
      taxLabel: (data['taxLabel'] as String?) ?? defaults.taxLabel,
      taxRate: ((data['taxRate'] as num?) ?? defaults.taxRate).toDouble(),
      logoBytes: logoBytes,
      logoFileName: data['logoFileName'] as String?,
    );
  }

  @override
  Future<BusinessProfile> saveProfile(BusinessProfile profile) async {
    final uid = userId;
    if (uid == null || uid.isEmpty) {
      throw StateError('Sign in to save your business profile.');
    }

    final payload = <String, dynamic>{
      'userId': uid,
      'businessName': profile.businessName,
      'address': profile.address,
      'phone': profile.phone,
      'email': profile.email,
      'currencyCode': profile.currencyCode,
      'taxEnabled': profile.taxEnabled,
      'taxLabel': profile.taxLabel,
      'taxRate': profile.taxRate,
      'logoBase64':
          profile.logoBytes != null ? base64Encode(profile.logoBytes!) : null,
      'logoFileName': profile.logoFileName,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };

    await _store.setDoc(_collection, uid, payload, merge: true);
    return profile;
  }
}
