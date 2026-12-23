import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../invoices/domain/invoice.dart';
import '../../invoices/presentation/invoices_controller.dart';
import '../domain/dashboard_summary.dart';

/// Derives live dashboard metrics and recent invoices from [invoicesControllerProvider].
final dashboardProvider = FutureProvider<DashboardSummary>((ref) async {
  final invoicesState = ref.watch(invoicesControllerProvider);

  if (invoicesState.isLoading && invoicesState.invoices.isEmpty) {
    // Wait briefly until initial load finishes; Riverpod rebuilds when state updates.
    return const DashboardSummary.empty();
  }

  if (invoicesState.errorMessage != null && invoicesState.invoices.isEmpty) {
    throw StateError(invoicesState.errorMessage!);
  }

  final invoices = invoicesState.invoices;
  if (invoices.isEmpty) {
    return const DashboardSummary.empty();
  }

  var totalSalesCents = 0;
  var outstandingCents = 0;
  var paidCount = 0;
  var unpaidCount = 0;

  for (final invoice in invoices) {
    totalSalesCents += invoice.grandTotalCents;
    outstandingCents += invoice.balanceDueCents;
    if (invoice.paymentStatus == InvoicePaymentStatus.paid) {
      paidCount++;
    } else {
      unpaidCount++;
    }
  }

  final sorted = [...invoices]
    ..sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));

  final recent = sorted.take(5).map((invoice) {
    return RecentInvoiceItem(
      id: invoice.id,
      invoiceNumber: invoice.invoiceNumber,
      customerName: invoice.customerNameSnapshot,
      amount: invoice.grandTotalCents / 100.0,
      date: invoice.invoiceDate,
      status: _mapStatus(invoice),
    );
  }).toList(growable: false);

  return DashboardSummary(
    totalSales: totalSalesCents / 100.0,
    totalInvoices: invoices.length,
    paidInvoices: paidCount,
    unpaidInvoices: unpaidCount,
    outstandingAmount: outstandingCents / 100.0,
    recentInvoices: recent,
  );
});

InvoiceStatus _mapStatus(Invoice invoice) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  switch (invoice.paymentStatus) {
    case InvoicePaymentStatus.paid:
      return InvoiceStatus.paid;
    case InvoicePaymentStatus.partiallyPaid:
      return InvoiceStatus.partiallyPaid;
    case InvoicePaymentStatus.overdue:
      return InvoiceStatus.overdue;
    case InvoicePaymentStatus.unpaid:
      if (invoice.dueDate.isBefore(today)) {
        return InvoiceStatus.overdue;
      }
      return InvoiceStatus.unpaid;
  }
}
