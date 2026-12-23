enum InvoiceStatus { paid, partiallyPaid, unpaid, overdue }

/// Lightweight summary model for a recent invoice row on the dashboard.
class RecentInvoiceItem {
  const RecentInvoiceItem({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.amount,
    required this.date,
    required this.status,
  });

  final String id;
  final String invoiceNumber;
  final String customerName;
  final double amount;
  final DateTime date;
  final InvoiceStatus status;
}

/// Aggregated billing metrics displayed on the dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.totalSales,
    required this.totalInvoices,
    required this.paidInvoices,
    required this.unpaidInvoices,
    required this.outstandingAmount,
    required this.recentInvoices,
  });

  const DashboardSummary.empty()
      : totalSales = 0,
        totalInvoices = 0,
        paidInvoices = 0,
        unpaidInvoices = 0,
        outstandingAmount = 0,
        recentInvoices = const [];

  final double totalSales;
  final int totalInvoices;
  final int paidInvoices;
  final int unpaidInvoices;
  final double outstandingAmount;
  final List<RecentInvoiceItem> recentInvoices;

  bool get isEmpty => totalInvoices == 0 && recentInvoices.isEmpty;
}
