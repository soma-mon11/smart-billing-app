import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/in_memory_invoice_repository.dart';
import '../domain/invoice.dart';
import '../domain/invoice_calculation_service.dart';
import '../domain/invoice_repository.dart';

/// Provides the pure [InvoiceCalculationService].
final invoiceCalculationServiceProvider = Provider<InvoiceCalculationService>(
  (ref) => const InvoiceCalculationService(),
);

/// Provides the active [InvoiceRepository].
/// Swap to FirestoreInvoiceRepository once Firebase is configured.
final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  return InMemoryInvoiceRepository(
    calculationService: ref.watch(invoiceCalculationServiceProvider),
  );
});

/// State for the Invoices list.
class InvoicesState {
  const InvoicesState({
    this.invoices = const [],
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<Invoice> invoices;
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  Invoice? findById(String id) {
    for (final invoice in invoices) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  InvoicesState copyWith({
    List<Invoice>? invoices,
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return InvoicesState(
      invoices: invoices ?? this.invoices,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Manages issued invoices listing.
class InvoicesController extends Notifier<InvoicesState> {
  @override
  InvoicesState build() {
    Future.microtask(loadInvoices);
    return const InvoicesState(isLoading: true);
  }

  Future<void> loadInvoices({String? successMessage}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await ref.read(invoiceRepositoryProvider).getInvoices();
      state = state.copyWith(
        invoices: list,
        isLoading: false,
        successMessage: successMessage,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load invoices.',
      );
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }
}

final invoicesControllerProvider =
    NotifierProvider<InvoicesController, InvoicesState>(
  InvoicesController.new,
);
