import '../../../core/firebase/firestore_store.dart';
import '../domain/product.dart';
import '../domain/product_exception.dart';
import '../domain/product_repository.dart';

/// Cloud Firestore implementation of [ProductRepository] isolated per [userId].
class FirestoreProductRepository implements ProductRepository {
  FirestoreProductRepository({
    required FirestoreStore store,
    required this.userId,
  }) : _store = store;

  final FirestoreStore _store;
  final String? userId;

  static const String _collection = 'products';

  String _requireUserId() {
    final uid = userId;
    if (uid == null || uid.isEmpty) {
      throw const ProductException('Please sign in to manage products.');
    }
    return uid;
  }

  Product _fromMap(Map<String, dynamic> data) {
    return Product(
      id: data['id'] as String,
      name: (data['name'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      unitPrice: ((data['unitPrice'] as num?) ?? 0).toDouble(),
      unit: (data['unit'] as String?) ?? '',
    );
  }

  @override
  Future<List<Product>> getProducts() async {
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
  Future<Product?> getProductById(String id) async {
    final uid = userId;
    if (uid == null || uid.isEmpty) return null;

    final data = await _store.getDoc(_collection, id);
    if (data == null || data['userId'] != uid) return null;
    return _fromMap(data);
  }

  @override
  Future<Product> addProduct({
    required String name,
    required String description,
    required double unitPrice,
    required String unit,
  }) async {
    final uid = _requireUserId();
    if (name.trim().isEmpty) {
      throw const ProductException('Product name is required.');
    }
    if (unitPrice <= 0) {
      throw const ProductException('Price must be greater than zero.');
    }
    if (unit.trim().isEmpty) {
      throw const ProductException('Unit is required.');
    }

    final id = 'prod_${DateTime.now().microsecondsSinceEpoch}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final product = Product(
      id: id,
      name: name.trim(),
      description: description.trim(),
      unitPrice: unitPrice,
      unit: unit.trim(),
    );

    await _store.setDoc(_collection, id, {
      'id': product.id,
      'userId': uid,
      'name': product.name,
      'description': product.description,
      'unitPrice': product.unitPrice,
      'unit': product.unit,
      'createdAt': nowIso,
      'updatedAt': nowIso,
    });

    return product;
  }

  @override
  Future<Product> updateProduct(Product product) async {
    final uid = _requireUserId();
    final existingDoc = await _store.getDoc(_collection, product.id);
    if (existingDoc == null || existingDoc['userId'] != uid) {
      throw const ProductException('Product not found.');
    }

    if (product.name.trim().isEmpty) {
      throw const ProductException('Product name is required.');
    }
    if (product.unitPrice <= 0) {
      throw const ProductException('Price must be greater than zero.');
    }
    if (product.unit.trim().isEmpty) {
      throw const ProductException('Unit is required.');
    }

    final updated = product.copyWith(
      name: product.name.trim(),
      description: product.description.trim(),
      unit: product.unit.trim(),
    );

    await _store.setDoc(
      _collection,
      updated.id,
      {
        'id': updated.id,
        'userId': uid,
        'name': updated.name,
        'description': updated.description,
        'unitPrice': updated.unitPrice,
        'unit': updated.unit,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      merge: true,
    );

    return updated;
  }

  @override
  Future<void> deleteProduct(String id) async {
    final uid = _requireUserId();
    final existingDoc = await _store.getDoc(_collection, id);
    if (existingDoc == null || existingDoc['userId'] != uid) {
      throw const ProductException('Product not found.');
    }
    await _store.deleteDoc(_collection, id);
  }
}
