import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/firebase/firestore_store.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/firestore_product_repository.dart';
import '../data/in_memory_product_repository.dart';
import '../domain/product.dart';
import '../domain/product_exception.dart';
import '../domain/product_repository.dart';

/// Provides the active [ProductRepository].
/// Uses [FirestoreProductRepository] when Firebase is initialized, otherwise
/// falls back to [InMemoryProductRepository].
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  if (FirebaseBootstrap.isInitialized) {
    final uid = ref.watch(authControllerProvider.select((s) => s.user?.uid));
    return FirestoreProductRepository(
      store: CloudFirestoreStore(FirebaseFirestore.instance),
      userId: uid,
    );
  }
  return InMemoryProductRepository();
});

/// State for Product Management.
class ProductsState {
  const ProductsState({
    this.products = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<Product> products;
  final String searchQuery;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  List<Product> get filteredProducts {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return products;
    return products.where((p) {
      return p.id.toLowerCase().contains(query) ||
          p.name.toLowerCase().contains(query) ||
          p.description.toLowerCase().contains(query) ||
          p.unit.toLowerCase().contains(query);
    }).toList();
  }

  Product? findById(String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  ProductsState copyWith({
    List<Product>? products,
    String? searchQuery,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return ProductsState(
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Manages product listing, search, and CRUD operations.
class ProductsController extends Notifier<ProductsState> {
  @override
  ProductsState build() {
    ref.watch(productRepositoryProvider);
    Future.microtask(loadProducts);
    return const ProductsState(isLoading: true);
  }

  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await ref.read(productRepositoryProvider).getProducts();
      state = state.copyWith(products: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load products.',
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<Product?> addProduct({
    required String name,
    required String description,
    required double unitPrice,
    required String unit,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(productRepositoryProvider);
      final created = await repo.addProduct(
        name: name,
        description: description,
        unitPrice: unitPrice,
        unit: unit,
      );
      final updatedList = await repo.getProducts();
      state = state.copyWith(
        products: updatedList,
        isSubmitting: false,
        successMessage: 'Product "${created.name}" added.',
      );
      return created;
    } on ProductException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to add product. Please try again.',
      );
      return null;
    }
  }

  Future<bool> updateProduct(Product product) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(productRepositoryProvider);
      final updated = await repo.updateProduct(product);
      final updatedList = await repo.getProducts();
      state = state.copyWith(
        products: updatedList,
        isSubmitting: false,
        successMessage: 'Product "${updated.name}" updated.',
      );
      return true;
    } on ProductException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to update product. Please try again.',
      );
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(productRepositoryProvider);
      await repo.deleteProduct(id);
      final updatedList = await repo.getProducts();
      state = state.copyWith(
        products: updatedList,
        isSubmitting: false,
        successMessage: 'Product deleted.',
      );
      return true;
    } on ProductException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to delete product. Please try again.',
      );
      return false;
    }
  }
}

final productsControllerProvider =
    NotifierProvider<ProductsController, ProductsState>(
  ProductsController.new,
);
