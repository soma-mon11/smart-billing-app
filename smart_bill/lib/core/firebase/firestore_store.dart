import 'package:cloud_firestore/cloud_firestore.dart';

/// Minimal abstraction over Cloud Firestore operations used by SmartBill
/// repositories. Allows production code to run directly against
/// [FirebaseFirestore] while keeping repository logic unit-testable.
abstract interface class FirestoreStore {
  Future<Map<String, dynamic>?> getDoc(String collection, String docId);

  Future<void> setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  });

  Future<void> deleteDoc(String collection, String docId);

  Future<List<Map<String, dynamic>>> queryCollection(
    String collection, {
    required String userId,
    String? equalsField,
    Object? equalsValue,
  });

  Future<T> runTransaction<T>(
    Future<T> Function(FirestoreTransaction tx) action,
  );
}

/// Transaction handle passed to [FirestoreStore.runTransaction].
abstract interface class FirestoreTransaction {
  Future<Map<String, dynamic>?> getDoc(String collection, String docId);

  void setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  });

  void updateDoc(
    String collection,
    String docId,
    Map<String, dynamic> data,
  );
}

/// Production [FirestoreStore] backed by [FirebaseFirestore].
class CloudFirestoreStore implements FirestoreStore {
  CloudFirestoreStore(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<Map<String, dynamic>?> getDoc(String collection, String docId) async {
    final snap = await _firestore.collection(collection).doc(docId).get();
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null) return null;
    return <String, dynamic>{...data, 'id': data['id'] ?? snap.id};
  }

  @override
  Future<void> setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    await _firestore
        .collection(collection)
        .doc(docId)
        .set(data, SetOptions(merge: merge));
  }

  @override
  Future<void> deleteDoc(String collection, String docId) async {
    await _firestore.collection(collection).doc(docId).delete();
  }

  @override
  Future<List<Map<String, dynamic>>> queryCollection(
    String collection, {
    required String userId,
    String? equalsField,
    Object? equalsValue,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection(collection)
        .where('userId', isEqualTo: userId);
    if (equalsField != null && equalsValue != null) {
      query = query.where(equalsField, isEqualTo: equalsValue);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => <String, dynamic>{...doc.data(), 'id': doc.data()['id'] ?? doc.id})
        .toList();
  }

  @override
  Future<T> runTransaction<T>(
    Future<T> Function(FirestoreTransaction tx) action,
  ) {
    return _firestore.runTransaction((transaction) async {
      final wrapper = _CloudFirestoreTransaction(_firestore, transaction);
      return action(wrapper);
    });
  }
}

class _CloudFirestoreTransaction implements FirestoreTransaction {
  _CloudFirestoreTransaction(this._firestore, this._transaction);

  final FirebaseFirestore _firestore;
  final Transaction _transaction;

  @override
  Future<Map<String, dynamic>?> getDoc(String collection, String docId) async {
    final ref = _firestore.collection(collection).doc(docId);
    final snap = await _transaction.get(ref);
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null) return null;
    return <String, dynamic>{...data, 'id': data['id'] ?? snap.id};
  }

  @override
  void setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) {
    final ref = _firestore.collection(collection).doc(docId);
    _transaction.set(ref, data, SetOptions(merge: merge));
  }

  @override
  void updateDoc(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) {
    final ref = _firestore.collection(collection).doc(docId);
    _transaction.update(ref, data);
  }
}

/// Converts Firestore [Timestamp], [DateTime], or ISO-8601 strings to [DateTime].
DateTime parseFirestoreDate(Object? value, {DateTime? fallback}) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  return fallback ?? DateTime.now();
}
