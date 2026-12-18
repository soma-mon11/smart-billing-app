import '../domain/product.dart';
import '../domain/product_exception.dart';
import '../domain/product_repository.dart';

/// Local in-memory implementation of [ProductRepository].
class InMemoryProductRepository implements ProductRepository {
  int _nextSequence = 1004;

  final List<Product> _products = [
    const Product(
      id: 'PROD-1001',
      name: 'UI/UX Design',
      description: 'Interface design, wireframes, and interactive prototypes.',
      unitPrice: 85.00,
      unit: 'hour',
    ),
    const Product(
      id: 'PROD-1002',
      name: 'Flutter App Development',
      description: 'Cross-platform mobile and web application engineering.',
      unitPrice: 110.00,
      unit: 'hour',
    ),
    const Product(
      id: 'PROD-1003',
      name: 'Monthly Cloud Maintenance',
      description: 'Monitoring, backups, and dependency updates.',
      unitPrice: 250.00,
      unit: 'month',
    ),
  ];

  @override
  Future<List<Product>> getProducts() async {
    return List<Product>.unmodifiable(_products);
  }

  @override
  Future<Product?> getProductById(String id) async {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  @override
  Future<Product> addProduct({
    required String name,
    required String description,
    required double unitPrice,
    required String unit,
  }) async {
    if (unitPrice < 0) {
      throw const ProductException('Unit price cannot be negative.');
    }

    final created = Product(
      id: 'PROD-${_nextSequence++}',
      name: name.trim(),
      description: description.trim(),
      unitPrice: unitPrice,
      unit: unit.trim(),
    );
    _products.insert(0, created);
    return created;
  }

  @override
  Future<Product> updateProduct(Product product) async {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index == -1) {
      throw const ProductException('Product not found.');
    }
    if (product.unitPrice < 0) {
      throw const ProductException('Unit price cannot be negative.');
    }

    final updated = product.copyWith(
      name: product.name.trim(),
      description: product.description.trim(),
      unit: product.unit.trim(),
    );
    _products[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteProduct(String id) async {
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw const ProductException('Product not found.');
    }
    _products.removeAt(index);
  }
}
