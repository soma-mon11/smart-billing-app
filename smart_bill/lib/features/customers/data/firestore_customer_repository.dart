import '../../../core/firebase/firestore_store.dart';
import '../domain/customer.dart';
import '../domain/customer_exception.dart';
import '../domain/customer_repository.dart';

/// Cloud Firestore implementation of [CustomerRepository] isolated per [userId].
class FirestoreCustomerRepository implements CustomerRepository {
  FirestoreCustomerRepository({
    required FirestoreStore store,
    required this.userId,
  }) : _store = store;

  final FirestoreStore _store;
  final String? userId;

  static const String _collection = 'customers';

  String _requireUserId() {
    final uid = userId;
    if (uid == null || uid.isEmpty) {
      throw const CustomerException('Please sign in to manage customers.');
    }
    return uid;
  }

  Customer _fromMap(Map<String, dynamic> data) {
    return Customer(
      id: data['id'] as String,
      name: (data['name'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
    );
  }

  @override
  Future<List<Customer>> getCustomers() async {
    final uid = userId;
    if (uid == null || uid.isEmpty) return const [];

    final docs = await _store.queryCollection(_collection, userId: uid);
    docs.sort((a, b) {
      final aTime = parseFirestoreDate(a['createdAt']);
      final bTime = parseFirestoreDate(b['createdAt']);
      return bTime.compareTo(aTime);
    });
    return docs.map(_fromMap).toList(growable: false);
  }

  @override
  Future<Customer?> getCustomerById(String id) async {
    final uid = userId;
    if (uid == null || uid.isEmpty) return null;

    final data = await _store.getDoc(_collection, id);
    if (data == null || data['userId'] != uid) return null;
    return _fromMap(data);
  }

  @override
  Future<Customer> addCustomer({
    required String name,
    required String phone,
    required String email,
    required String address,
  }) async {
    final uid = _requireUserId();
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPhone = phone.trim();

    final existing = await getCustomers();
    final duplicate = existing.any(
      (c) =>
          c.email.trim().toLowerCase() == trimmedEmail ||
          c.phone.trim() == trimmedPhone,
    );
    if (duplicate) {
      throw const CustomerException(
        'A customer with this email or phone number already exists.',
      );
    }

    final id = 'cust_${DateTime.now().microsecondsSinceEpoch}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final customer = Customer(
      id: id,
      name: name.trim(),
      phone: trimmedPhone,
      email: email.trim(),
      address: address.trim(),
    );

    await _store.setDoc(_collection, id, {
      'id': customer.id,
      'userId': uid,
      'name': customer.name,
      'phone': customer.phone,
      'email': customer.email,
      'address': customer.address,
      'createdAt': nowIso,
      'updatedAt': nowIso,
    });

    return customer;
  }

  @override
  Future<Customer> updateCustomer(Customer customer) async {
    final uid = _requireUserId();
    final existingDoc = await _store.getDoc(_collection, customer.id);
    if (existingDoc == null || existingDoc['userId'] != uid) {
      throw const CustomerException('Customer not found.');
    }

    final trimmedEmail = customer.email.trim().toLowerCase();
    final trimmedPhone = customer.phone.trim();
    final existing = await getCustomers();
    final duplicate = existing.any(
      (c) =>
          c.id != customer.id &&
          (c.email.trim().toLowerCase() == trimmedEmail ||
              c.phone.trim() == trimmedPhone),
    );
    if (duplicate) {
      throw const CustomerException(
        'Another customer with this email or phone number already exists.',
      );
    }

    final updated = customer.copyWith(
      name: customer.name.trim(),
      phone: trimmedPhone,
      email: customer.email.trim(),
      address: customer.address.trim(),
    );

    await _store.setDoc(
      _collection,
      updated.id,
      {
        'id': updated.id,
        'userId': uid,
        'name': updated.name,
        'phone': updated.phone,
        'email': updated.email,
        'address': updated.address,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      merge: true,
    );

    return updated;
  }

  @override
  Future<void> deleteCustomer(String id) async {
    final uid = _requireUserId();
    final existingDoc = await _store.getDoc(_collection, id);
    if (existingDoc == null || existingDoc['userId'] != uid) {
      throw const CustomerException('Customer not found.');
    }
    await _store.deleteDoc(_collection, id);
  }
}
