import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/firebase/firestore_store.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/firestore_invoice_repository.dart';
import '../data/in_memory_invoice_repository.dart';
import '../domain/invoice.dart';
import '../domain/invoice_calculation_service.dart';
import '../domain/invoice_exception.dart';
import '../domain/invoice_pdf_service.dart';
import '../domain/invoice_repository.dart';

/// Provides the pure [InvoiceCalculationService].
final invoiceCalculationServiceProvider = Provider<InvoiceCalculationService>(
  (ref) => const InvoiceCalculationService(),
);

/// Provides the [InvoicePdfService] for generating snapshot-based invoice PDFs.
final invoicePdfServiceProvider = Provider<InvoicePdfService>(
  (ref) => const InvoicePdfService(),
);

/// Provides the active [InvoiceRepository].
/// Uses [FirestoreInvoiceRepository] when Firebase is initialized, otherwise
/// falls back to [InMemoryInvoiceRepository].
final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  final calculationService = ref.watch(invoiceCalculationServiceProvider);
  if (FirebaseBootstrap.isInitialized) {
    final uid = ref.watch(authControllerProvider.select((s) => s.user?.uid));
    return FirestoreInvoiceRepository(
      store: CloudFirestoreStore(FirebaseFirestore.instance),
      userId: uid,
      calculationService: calculationService,
    );
  }
  return InMemoryInvoiceRepository(calculationService: calculationService);
});

/// State for Invoices listing, search, filters, and payment recording.
class InvoicesState {
  const InvoicesState({
    this.invoices = const [],
    this.searchQuery = '',
    this.statusFilter,
    this.dateFilter,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<Invoice> invoices;
  final String searchQuery;
  final InvoicePaymentStatus? statusFilter;
  final DateTime? dateFilter;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      statusFilter != null ||
      dateFilter != null;

  List<Invoice> get filteredInvoices {
    final query = searchQuery.trim().toLowerCase();
    return invoices.where((invoice) {
      if (query.isNotEmpty) {
        final matchesNumber =
            invoice.invoiceNumber.toLowerCase().contains(query);
        final matchesCustomer =
            invoice.customerNameSnapshot.toLowerCase().contains(query);
        if (!matchesNumber && !matchesCustomer) return false;
      }

      if (statusFilter != null && invoice.paymentStatus != statusFilter) {
        return false;
      }

      if (dateFilter != null) {
        final d = invoice.invoiceDate;
        final f = dateFilter!;
        if (d.year != f.year || d.month != f.month || d.day != f.day) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Invoice? findById(String id) {
    for (final invoice in invoices) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  InvoicesState copyWith({
    List<Invoice>? invoices,
    String? searchQuery,
    InvoicePaymentStatus? statusFilter,
    bool clearStatusFilter = false,
    DateTime? dateFilter,
    bool clearDateFilter = false,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return InvoicesState(
      invoices: invoices ?? this.invoices,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      dateFilter: clearDateFilter ? null : (dateFilter ?? this.dateFilter),
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Manages issued invoices listing, filtering, and payment recording.
class InvoicesController extends Notifier<InvoicesState> {
  @override
  InvoicesState build() {
    ref.watch(invoiceRepositoryProvider);
    Future.microtask(loadInvoices);
    return const InvoicesState(isLoading: true);
  }

  Future<void> loadInvoices({String? successMessage}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await ref.read(invoiceRepositoryProvider).getInvoices();
      if (!ref.mounted) return;
      state = state.copyWith(
        invoices: list,
        isLoading: false,
        successMessage: successMessage,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load invoices.',
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setStatusFilter(InvoicePaymentStatus? status) {
    state = state.copyWith(
      statusFilter: status,
      clearStatusFilter: status == null,
    );
  }

  void setDateFilter(DateTime? date) {
    state = state.copyWith(
      dateFilter: date,
      clearDateFilter: date == null,
    );
  }

  void clearFilters() {
    state = state.copyWith(
      searchQuery: '',
      clearStatusFilter: true,
      clearDateFilter: true,
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<bool> recordPayment({
    required String invoiceId,
    required int amountCents,
    required String method,
    DateTime? paidAt,
    String? note,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final repo = ref.read(invoiceRepositoryProvider);
      final updated = await repo.recordPayment(
        invoiceId: invoiceId,
        amountCents: amountCents,
        method: method,
        paidAt: paidAt,
        note: note,
      );
      final list = await repo.getInvoices();
      state = state.copyWith(
        invoices: list,
        isSubmitting: false,
        successMessage: 'Payment recorded for ${updated.invoiceNumber}.',
      );
      return true;
    } on InvoiceException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to record payment. Please try again.',
      );
      return false;
    }
  }
}

final invoicesControllerProvider =
    NotifierProvider<InvoicesController, InvoicesState>(
  InvoicesController.new,
);
