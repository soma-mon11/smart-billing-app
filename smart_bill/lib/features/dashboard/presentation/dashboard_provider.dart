import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/dashboard_summary.dart';

/// Provides dashboard metrics and recent invoices using mock data.
/// Will be connected to Cloud Firestore in a later phase.
final dashboardProvider = FutureProvider<DashboardSummary>((ref) async {
  return DashboardSummary(
    totalSales: 18450.00,
    totalInvoices: 24,
    paidInvoices: 18,
    unpaidInvoices: 6,
    outstandingAmount: 3290.50,
    recentInvoices: [
      RecentInvoiceItem(
        id: '1',
        invoiceNumber: 'INV-1024',
        customerName: 'Apex Studio',
        amount: 1250.00,
        date: DateTime(2026, 12, 16),
        status: InvoiceStatus.paid,
      ),
      RecentInvoiceItem(
        id: '2',
        invoiceNumber: 'INV-1023',
        customerName: 'Northwind Traders',
        amount: 840.50,
        date: DateTime(2026, 12, 15),
        status: InvoiceStatus.unpaid,
      ),
      RecentInvoiceItem(
        id: '3',
        invoiceNumber: 'INV-1022',
        customerName: 'Brightleaf Coffee',
        amount: 620.00,
        date: DateTime(2026, 12, 12),
        status: InvoiceStatus.paid,
      ),
      RecentInvoiceItem(
        id: '4',
        invoiceNumber: 'INV-1021',
        customerName: 'Horizon Logistics',
        amount: 1450.00,
        date: DateTime(2026, 12, 8),
        status: InvoiceStatus.overdue,
      ),
      RecentInvoiceItem(
        id: '5',
        invoiceNumber: 'INV-1020',
        customerName: 'Silverline Retail',
        amount: 490.00,
        date: DateTime(2026, 12, 5),
        status: InvoiceStatus.paid,
      ),
    ],
  );
});
