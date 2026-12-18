import '../domain/customer.dart';
import '../domain/customer_exception.dart';
import '../domain/customer_repository.dart';

/// Local in-memory implementation of [CustomerRepository] with duplicate checks.
class InMemoryCustomerRepository implements CustomerRepository {
  int _nextSequence = 1004;

  final List<Customer> _customers = [
    const Customer(
      id: 'CUST-1001',
      name: 'Apex Studio',
      phone: '+1 555 210 3401',
      email: 'accounts@apexstudio.com',
      address: '410 Pine Street, Seattle, WA 98101',
    ),
    const Customer(
      id: 'CUST-1002',
      name: 'Northwind Traders',
      phone: '+1 555 390 1122',
      email: 'billing@northwind.io',
      address: '88 Harbor Ave, Portland, OR 97204',
    ),
    const Customer(
      id: 'CUST-1003',
      name: 'Brightleaf Coffee',
      phone: '+1 555 480 7790',
      email: 'finance@brightleaf.co',
      address: '27 Cedar Lane, Austin, TX 78701',
    ),
  ];

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _normalizePhone(String phone) =>
      phone.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');

  void _ensureNoDuplicate({
    required String email,
    required String phone,
    String? excludeId,
  }) {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedPhone = _normalizePhone(phone);

    for (final existing in _customers) {
      if (excludeId != null && existing.id == excludeId) continue;

      if (_normalizeEmail(existing.email) == normalizedEmail) {
        throw const CustomerException(
          'A customer with this email already exists.',
        );
      }
      if (_normalizePhone(existing.phone) == normalizedPhone) {
        throw const CustomerException(
          'A customer with this phone number already exists.',
        );
      }
    }
  }

  @override
  Future<List<Customer>> getCustomers() async {
    return List<Customer>.unmodifiable(_customers);
  }

  @override
  Future<Customer?> getCustomerById(String id) async {
    for (final customer in _customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  @override
  Future<Customer> addCustomer({
    required String name,
    required String phone,
    required String email,
    required String address,
  }) async {
    _ensureNoDuplicate(email: email, phone: phone);

    final created = Customer(
      id: 'CUST-${_nextSequence++}',
      name: name.trim(),
      phone: phone.trim(),
      email: email.trim(),
      address: address.trim(),
    );
    _customers.insert(0, created);
    return created;
  }

  @override
  Future<Customer> updateCustomer(Customer customer) async {
    final index = _customers.indexWhere((c) => c.id == customer.id);
    if (index == -1) {
      throw const CustomerException('Customer not found.');
    }

    _ensureNoDuplicate(
      email: customer.email,
      phone: customer.phone,
      excludeId: customer.id,
    );

    final updated = customer.copyWith(
      name: customer.name.trim(),
      phone: customer.phone.trim(),
      email: customer.email.trim(),
      address: customer.address.trim(),
    );
    _customers[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteCustomer(String id) async {
    final index = _customers.indexWhere((c) => c.id == id);
    if (index == -1) {
      throw const CustomerException('Customer not found.');
    }
    _customers.removeAt(index);
  }
}
