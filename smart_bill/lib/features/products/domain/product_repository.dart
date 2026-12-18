import 'product.dart';

/// Persistence contract for Product Management.
/// Ready to be backed by Cloud Firestore in a later phase.
abstract interface class ProductRepository {
  Future<List<Product>> getProducts();

  Future<Product?> getProductById(String id);

  Future<Product> addProduct({
    required String name,
    required String description,
    required double unitPrice,
    required String unit,
  });

  Future<Product> updateProduct(Product product);

  Future<void> deleteProduct(String id);
}
