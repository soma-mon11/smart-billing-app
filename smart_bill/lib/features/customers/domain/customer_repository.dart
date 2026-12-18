import 'customer.dart';

/// Persistence contract for Customer Management.
/// Ready to be backed by Cloud Firestore in a later phase.
abstract interface class CustomerRepository {
  Future<List<Customer>> getCustomers();

  Future<Customer?> getCustomerById(String id);

  Future<Customer> addCustomer({
    required String name,
    required String phone,
    required String email,
    required String address,
  });

  Future<Customer> updateCustomer(Customer customer);

  Future<void> deleteCustomer(String id);
}
