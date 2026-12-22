import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_bill/core/firebase/firestore_store.dart';
import 'package:smart_bill/features/auth/domain/auth_repository.dart';
import 'package:smart_bill/features/auth/domain/auth_user.dart';
import 'package:smart_bill/features/auth/presentation/auth_controller.dart';
import 'package:smart_bill/features/business/data/firestore_business_repository.dart';
import 'package:smart_bill/features/business/domain/business_profile.dart';
import 'package:smart_bill/features/business/presentation/business_profile_controller.dart';
import 'package:smart_bill/features/customers/data/firestore_customer_repository.dart';
import 'package:smart_bill/features/customers/domain/customer_exception.dart';
import 'package:smart_bill/features/customers/presentation/customers_controller.dart';
import 'package:smart_bill/features/invoices/data/firestore_invoice_repository.dart';
import 'package:smart_bill/features/invoices/domain/invoice.dart';
import 'package:smart_bill/features/invoices/domain/invoice_exception.dart';
import 'package:smart_bill/features/invoices/presentation/invoices_controller.dart';
import 'package:smart_bill/features/payments/domain/payment_method.dart';
import 'package:smart_bill/features/products/data/firestore_product_repository.dart';
import 'package:smart_bill/features/products/presentation/products_controller.dart';

/// Persistent in-memory [FirestoreStore] simulating Cloud Firestore across
/// repository and app restarts.
class FakeFirestoreStore implements FirestoreStore {
  final Map<String, Map<String, Map<String, dynamic>>> collections = {};

  Map<String, Map<String, dynamic>> _col(String name) =>
      collections.putIfAbsent(name, () => {});

  @override
  Future<Map<String, dynamic>?> getDoc(String collection, String docId) async {
    final doc = _col(collection)[docId];
    return doc == null ? null : Map<String, dynamic>.from(doc);
  }

  @override
  Future<void> setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    final col = _col(collection);
    if (merge && col.containsKey(docId)) {
      col[docId] = <String, dynamic>{...col[docId]!, ...data};
    } else {
      col[docId] = Map<String, dynamic>.from(data);
    }
  }

  @override
  Future<void> deleteDoc(String collection, String docId) async {
    _col(collection).remove(docId);
  }

  @override
  Future<List<Map<String, dynamic>>> queryCollection(
    String collection, {
    required String userId,
    String? equalsField,
    Object? equalsValue,
  }) async {
    return _col(collection).values.where((doc) {
      if (doc['userId'] != userId) return false;
      if (equalsField != null && doc[equalsField] != equalsValue) return false;
      return true;
    }).map((doc) => Map<String, dynamic>.from(doc)).toList();
  }

  @override
  Future<T> runTransaction<T>(
    Future<T> Function(FirestoreTransaction tx) action,
  ) async {
    final tx = _FakeTransaction(this);
    return action(tx);
  }
}

class _FakeTransaction implements FirestoreTransaction {
  _FakeTransaction(this._store);

  final FakeFirestoreStore _store;

  @override
  Future<Map<String, dynamic>?> getDoc(String collection, String docId) =>
      _store.getDoc(collection, docId);

  @override
  void setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) {
    final col = _store._col(collection);
    if (merge && col.containsKey(docId)) {
      col[docId] = <String, dynamic>{...col[docId]!, ...data};
    } else {
      col[docId] = Map<String, dynamic>.from(data);
    }
  }

  @override
  void updateDoc(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) {
    final col = _store._col(collection);
    final existing = col[docId];
    if (existing == null) {
      throw StateError('Document $collection/$docId does not exist.');
    }
    col[docId] = <String, dynamic>{...existing, ...data};
  }
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? initialUser}) : _current = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  String? lastPasswordResetEmail;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  AuthUser? get currentUser => _current;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _current = AuthUser(uid: 'uid_${email.hashCode}', email: email);
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _current = AuthUser(
      uid: 'uid_${email.hashCode}',
      email: email,
      displayName: fullName,
    );
    _controller.add(_current);
    return _current!;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    lastPasswordResetEmail = email;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }
}

void main() {
  group('Firestore persistence across restarts', () {
    test('persists business profile, customers, products, invoices, and payments',
        () async {
      final store = FakeFirestoreStore();
      const userId = 'user_alpha';

      // Session 1: Create business profile, customer, product, invoice, and payments.
      final businessRepo1 =
          FirestoreBusinessRepository(store: store, userId: userId);
      final customerRepo1 =
          FirestoreCustomerRepository(store: store, userId: userId);
      final productRepo1 =
          FirestoreProductRepository(store: store, userId: userId);
      final invoiceRepo1 =
          FirestoreInvoiceRepository(store: store, userId: userId);

      await businessRepo1.saveProfile(
        BusinessProfile.defaults().copyWith(
          businessName: 'Alpha Design LLC',
          currencyCode: 'EUR',
          taxRate: 18.0,
          logoBytes: Uint8List.fromList([137, 80, 78, 71]),
          logoFileName: 'alpha.png',
        ),
      );

      final customer = await customerRepo1.addCustomer(
        name: 'Northwind Traders',
        phone: '+1 555 200 3000',
        email: 'ap@northwind.test',
        address: '742 Evergreen Terrace',
      );

      final product = await productRepo1.addProduct(
        name: 'Architecture Audit',
        description: 'System review',
        unitPrice: 150.0,
        unit: 'hour',
      );

      final invoice = await invoiceRepo1.createInvoice(
        customerId: customer.id,
        customerNameSnapshot: customer.name,
        invoiceDate: DateTime(2026, 12, 1),
        dueDate: DateTime(2026, 12, 15),
        items: [
          InvoiceItem(
            productId: product.id,
            productNameSnapshot: product.name,
            unitSnapshot: product.unit,
            unitPriceCentsSnapshot: 15000,
            quantity: 2,
            itemTotalCents: 30000,
          ),
        ],
        discountCents: 0,
        taxEnabled: false,
        taxRateBasisPoints: 0,
      );

      // Partial payment of $100.00
      final afterPartial = await invoiceRepo1.recordPayment(
        invoiceId: invoice.id,
        amountCents: 10000,
        method: PaymentMethod.upi.label,
        paidAt: DateTime(2026, 12, 5),
        note: 'First installment',
      );
      expect(afterPartial.paymentStatus, InvoicePaymentStatus.partiallyPaid);
      expect(afterPartial.balanceDueCents, 20000);

      // Reject over-balance payment
      expect(
        () => invoiceRepo1.recordPayment(
          invoiceId: invoice.id,
          amountCents: 20001,
          method: PaymentMethod.cash.label,
        ),
        throwsA(isA<InvoiceException>()),
      );

      // Session 2: Simulate app restart with brand-new repository instances.
      final businessRepo2 =
          FirestoreBusinessRepository(store: store, userId: userId);
      final customerRepo2 =
          FirestoreCustomerRepository(store: store, userId: userId);
      final productRepo2 =
          FirestoreProductRepository(store: store, userId: userId);
      final invoiceRepo2 =
          FirestoreInvoiceRepository(store: store, userId: userId);

      final loadedProfile = await businessRepo2.getProfile();
      expect(loadedProfile.businessName, 'Alpha Design LLC');
      expect(loadedProfile.currencyCode, 'EUR');
      expect(loadedProfile.taxRate, 18.0);
      expect(loadedProfile.logoBytes, Uint8List.fromList([137, 80, 78, 71]));

      final loadedCustomers = await customerRepo2.getCustomers();
      expect(loadedCustomers, hasLength(1));
      expect(loadedCustomers.first.name, 'Northwind Traders');

      final loadedProducts = await productRepo2.getProducts();
      expect(loadedProducts, hasLength(1));
      expect(loadedProducts.first.name, 'Architecture Audit');

      final loadedInvoices = await invoiceRepo2.getInvoices();
      expect(loadedInvoices, hasLength(1));
      expect(loadedInvoices.first.invoiceNumber, 'INV-1001');
      expect(loadedInvoices.first.amountPaidCents, 10000);
      expect(loadedInvoices.first.balanceDueCents, 20000);
      expect(
        loadedInvoices.first.paymentStatus,
        InvoicePaymentStatus.partiallyPaid,
      );
      expect(loadedInvoices.first.payments, hasLength(1));
      expect(loadedInvoices.first.payments.first.note, 'First installment');

      // Next invoice sequence continues from INV-1002
      expect(await invoiceRepo2.generateNextInvoiceNumber(), 'INV-1002');
    });

    test('enforces strict user data isolation between authenticated users',
        () async {
      final store = FakeFirestoreStore();
      final customerRepoA =
          FirestoreCustomerRepository(store: store, userId: 'user_A');
      final productRepoA =
          FirestoreProductRepository(store: store, userId: 'user_A');
      final invoiceRepoA =
          FirestoreInvoiceRepository(store: store, userId: 'user_A');

      final customerA = await customerRepoA.addCustomer(
        name: 'User A Client',
        phone: '111-222-3333',
        email: 'a@client.test',
        address: '100 A Street',
      );
      final productA = await productRepoA.addProduct(
        name: 'User A Service',
        description: 'Private',
        unitPrice: 99.0,
        unit: 'hr',
      );
      final invoiceA = await invoiceRepoA.createInvoice(
        customerId: customerA.id,
        customerNameSnapshot: customerA.name,
        invoiceDate: DateTime(2026, 12, 1),
        dueDate: DateTime(2026, 12, 10),
        items: [
          InvoiceItem(
            productId: productA.id,
            productNameSnapshot: productA.name,
            unitSnapshot: productA.unit,
            unitPriceCentsSnapshot: 9900,
            quantity: 1,
            itemTotalCents: 9900,
          ),
        ],
        discountCents: 0,
        taxEnabled: false,
        taxRateBasisPoints: 0,
      );

      // User B cannot see or mutate User A's records.
      final customerRepoB =
          FirestoreCustomerRepository(store: store, userId: 'user_B');
      final productRepoB =
          FirestoreProductRepository(store: store, userId: 'user_B');
      final invoiceRepoB =
          FirestoreInvoiceRepository(store: store, userId: 'user_B');

      expect(await customerRepoB.getCustomers(), isEmpty);
      expect(await customerRepoB.getCustomerById(customerA.id), isNull);
      expect(await productRepoB.getProducts(), isEmpty);
      expect(await productRepoB.getProductById(productA.id), isNull);
      expect(await invoiceRepoB.getInvoices(), isEmpty);
      expect(await invoiceRepoB.getInvoiceById(invoiceA.id), isNull);

      expect(
        () => customerRepoB.deleteCustomer(customerA.id),
        throwsA(isA<CustomerException>()),
      );
      expect(
        () => invoiceRepoB.recordPayment(
          invoiceId: invoiceA.id,
          amountCents: 1000,
          method: 'Cash',
        ),
        throwsA(isA<InvoiceException>()),
      );
    });

    test('Riverpod controllers persist state across ProviderContainer restarts',
        () async {
      final store = FakeFirestoreStore();
      const user = AuthUser(uid: 'user_riverpod', email: 'owner@smartbill.app');
      final authRepo = FakeAuthRepository(initialUser: user);

      ProviderContainer buildContainer() => ProviderContainer(
            overrides: [
              authRepositoryProvider.overrideWithValue(authRepo),
              businessRepositoryProvider.overrideWith(
                (ref) => FirestoreBusinessRepository(
                  store: store,
                  userId: ref.watch(authControllerProvider).user?.uid,
                ),
              ),
              customerRepositoryProvider.overrideWith(
                (ref) => FirestoreCustomerRepository(
                  store: store,
                  userId: ref.watch(authControllerProvider).user?.uid,
                ),
              ),
              productRepositoryProvider.overrideWith(
                (ref) => FirestoreProductRepository(
                  store: store,
                  userId: ref.watch(authControllerProvider).user?.uid,
                ),
              ),
              invoiceRepositoryProvider.overrideWith(
                (ref) => FirestoreInvoiceRepository(
                  store: store,
                  userId: ref.watch(authControllerProvider).user?.uid,
                ),
              ),
            ],
          );

      // Container 1: Add customer, product, invoice, and record payment.
      final container1 = buildContainer();
      final customer =
          await container1.read(customersControllerProvider.notifier).addCustomer(
                name: 'Persisted Client',
                phone: '555-9999',
                email: 'client@persist.test',
                address: '1 Cloud Way',
              );
      expect(customer, isNotNull);

      final product =
          await container1.read(productsControllerProvider.notifier).addProduct(
                name: 'Cloud Setup',
                description: 'Firestore integration',
                unitPrice: 200.0,
                unit: 'pkg',
              );
      expect(product, isNotNull);

      final createdInvoice = await container1
          .read(invoiceRepositoryProvider)
          .createInvoice(
            customerId: customer!.id,
            customerNameSnapshot: customer.name,
            invoiceDate: DateTime(2026, 12, 1),
            dueDate: DateTime(2026, 12, 15),
            items: [
              InvoiceItem(
                productId: product!.id,
                productNameSnapshot: product.name,
                unitSnapshot: product.unit,
                unitPriceCentsSnapshot: 20000,
                quantity: 1,
                itemTotalCents: 20000,
              ),
            ],
            discountCents: 0,
            taxEnabled: false,
            taxRateBasisPoints: 0,
          );

      final paid = await container1
          .read(invoicesControllerProvider.notifier)
          .recordPayment(
            invoiceId: createdInvoice.id,
            amountCents: 20000,
            method: PaymentMethod.bankTransfer.label,
            note: 'Paid in full',
          );
      expect(paid, isTrue);
      container1.dispose();

      // Container 2: Simulate full app restart.
      final container2 = buildContainer();
      container2.listen(customersControllerProvider, (_, __) {});
      container2.listen(productsControllerProvider, (_, __) {});
      container2.listen(invoicesControllerProvider, (_, __) {});
      await container2.read(customersControllerProvider.notifier).loadCustomers();
      await container2.read(productsControllerProvider.notifier).loadProducts();
      await container2.read(invoicesControllerProvider.notifier).loadInvoices();

      final customersState = container2.read(customersControllerProvider);
      final productsState = container2.read(productsControllerProvider);
      final invoicesState = container2.read(invoicesControllerProvider);

      expect(customersState.customers.map((c) => c.name), ['Persisted Client']);
      expect(productsState.products.map((p) => p.name), ['Cloud Setup']);
      expect(invoicesState.invoices, hasLength(1));
      expect(invoicesState.invoices.first.paymentStatus, InvoicePaymentStatus.paid);
      expect(invoicesState.invoices.first.payments, hasLength(1));
      container2.dispose();
    });
  });
}
