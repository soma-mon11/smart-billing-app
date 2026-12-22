import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/firebase/firestore_store.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/firestore_customer_repository.dart';
import '../data/in_memory_customer_repository.dart';
import '../domain/customer.dart';
import '../domain/customer_exception.dart';
import '../domain/customer_repository.dart';

/// Provides the active [CustomerRepository].
/// Uses [FirestoreCustomerRepository] when Firebase is initialized, otherwise
/// falls back to [InMemoryCustomerRepository].
final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  if (FirebaseBootstrap.isInitialized) {
    final uid = ref.watch(authControllerProvider.select((s) => s.user?.uid));
    return FirestoreCustomerRepository(
      store: CloudFirestoreStore(FirebaseFirestore.instance),
      userId: uid,
    );
  }
  return InMemoryCustomerRepository();
});

/// State for Customer Management.
class CustomersState {
  const CustomersState({
    this.customers = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<Customer> customers;
  final String searchQuery;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  List<Customer> get filteredCustomers {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return customers;
    return customers.where((c) {
      return c.id.toLowerCase().contains(query) ||
          c.name.toLowerCase().contains(query) ||
          c.email.toLowerCase().contains(query) ||
          c.phone.toLowerCase().contains(query);
    }).toList();
  }

  Customer? findById(String id) {
    for (final customer in customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  CustomersState copyWith({
    List<Customer>? customers,
    String? searchQuery,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return CustomersState(
      customers: customers ?? this.customers,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Manages customer listing, search, and CRUD operations.
class CustomersController extends Notifier<CustomersState> {
  @override
  CustomersState build() {
    ref.watch(customerRepositoryProvider);
    Future.microtask(loadCustomers);
    return const CustomersState(isLoading: true);
  }

  Future<void> loadCustomers() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await ref.read(customerRepositoryProvider).getCustomers();
      state = state.copyWith(customers: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load customers.',
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<Customer?> addCustomer({
    required String name,
    required String phone,
    required String email,
    required String address,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(customerRepositoryProvider);
      final created = await repo.addCustomer(
        name: name,
        phone: phone,
        email: email,
        address: address,
      );
      final updatedList = await repo.getCustomers();
      state = state.copyWith(
        customers: updatedList,
        isSubmitting: false,
        successMessage: 'Customer "${created.name}" added.',
      );
      return created;
    } on CustomerException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to add customer. Please try again.',
      );
      return null;
    }
  }

  Future<bool> updateCustomer(Customer customer) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(customerRepositoryProvider);
      final updated = await repo.updateCustomer(customer);
      final updatedList = await repo.getCustomers();
      state = state.copyWith(
        customers: updatedList,
        isSubmitting: false,
        successMessage: 'Customer "${updated.name}" updated.',
      );
      return true;
    } on CustomerException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to update customer. Please try again.',
      );
      return false;
    }
  }

  Future<bool> deleteCustomer(String id) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(customerRepositoryProvider);
      await repo.deleteCustomer(id);
      final updatedList = await repo.getCustomers();
      state = state.copyWith(
        customers: updatedList,
        isSubmitting: false,
        successMessage: 'Customer deleted.',
      );
      return true;
    } on CustomerException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to delete customer. Please try again.',
      );
      return false;
    }
  }
}

final customersControllerProvider =
    NotifierProvider<CustomersController, CustomersState>(
  CustomersController.new,
);
