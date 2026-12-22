import 'invoice.dart';
import 'invoice_exception.dart';

/// Calculated financial totals for an invoice in integer minor currency units.
class InvoiceTotals {
  const InvoiceTotals({
    required this.subtotalCents,
    required this.discountCents,
    required this.taxableAmountCents,
    required this.taxCents,
    required this.grandTotalCents,
    required this.amountPaidCents,
    required this.balanceDueCents,
  });

  final int subtotalCents;
  final int discountCents;
  final int taxableAmountCents;
  final int taxCents;
  final int grandTotalCents;
  final int amountPaidCents;
  final int balanceDueCents;
}

/// Pure integer-based financial calculation service for invoices.
/// Avoids floating-point rounding drift by operating on minor currency units
/// (e.g. cents) and basis points (1% = 100 basis points).
class InvoiceCalculationService {
  const InvoiceCalculationService();

  /// Computes a line item total and validates quantity and unit price.
  int calculateItemTotalCents({
    required int unitPriceCents,
    required int quantity,
  }) {
    if (unitPriceCents < 0) {
      throw const InvoiceException('Unit price cannot be negative.');
    }
    if (quantity <= 0) {
      throw const InvoiceException('Quantity must be greater than zero.');
    }
    return unitPriceCents * quantity;
  }

  /// Parses a tax percentage string (e.g. "10" or "18.5") into basis points.
  /// Returns null if invalid or outside 0..100.
  int? parseTaxRateToBasisPoints(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(trimmed);
    if (match == null) return null;

    final whole = int.parse(match.group(1)!);
    final fracRaw = match.group(2) ?? '';
    final frac = int.parse(fracRaw.padRight(2, '0'));
    final basisPoints = whole * 100 + frac;
    if (basisPoints < 0 || basisPoints > 10000) return null;
    return basisPoints;
  }

  /// Computes and validates all invoice totals in minor currency units.
  InvoiceTotals calculateTotals({
    required List<InvoiceItem> items,
    int discountCents = 0,
    bool taxEnabled = false,
    int taxRateBasisPoints = 0,
    int amountPaidCents = 0,
  }) {
    var subtotalCents = 0;
    for (final item in items) {
      final expectedTotal = calculateItemTotalCents(
        unitPriceCents: item.unitPriceCentsSnapshot,
        quantity: item.quantity,
      );
      if (item.itemTotalCents != expectedTotal) {
        throw const InvoiceException(
          'Invoice item total does not match unit price and quantity.',
        );
      }
      subtotalCents += expectedTotal;
    }

    if (discountCents < 0) {
      throw const InvoiceException('Discount cannot be negative.');
    }
    if (discountCents > subtotalCents) {
      throw const InvoiceException('Discount cannot exceed subtotal.');
    }
    if (taxRateBasisPoints < 0 || taxRateBasisPoints > 10000) {
      throw const InvoiceException('Tax rate must be between 0% and 100%.');
    }
    if (amountPaidCents < 0) {
      throw const InvoiceException('Amount paid cannot be negative.');
    }

    final taxableAmountCents = subtotalCents - discountCents;
    final taxCents = taxEnabled && taxRateBasisPoints > 0
        ? (taxableAmountCents * taxRateBasisPoints + 5000) ~/ 10000
        : 0;
    final grandTotalCents = taxableAmountCents + taxCents;

    if (grandTotalCents < 0) {
      throw const InvoiceException('Grand total cannot be negative.');
    }

    final balanceDueCents =
        amountPaidCents >= grandTotalCents ? 0 : grandTotalCents - amountPaidCents;

    return InvoiceTotals(
      subtotalCents: subtotalCents,
      discountCents: discountCents,
      taxableAmountCents: taxableAmountCents,
      taxCents: taxCents,
      grandTotalCents: grandTotalCents,
      amountPaidCents: amountPaidCents,
      balanceDueCents: balanceDueCents,
    );
  }

  /// Calculates total paid minor currency units from recorded payment history.
  int calculateTotalPaidCents(List<InvoicePaymentRecord> payments) {
    var totalPaidCents = 0;
    for (final payment in payments) {
      if (payment.amountCents <= 0) {
        throw const InvoiceException(
          'Recorded payment amount must be greater than zero.',
        );
      }
      totalPaidCents += payment.amountCents;
    }
    return totalPaidCents;
  }

  /// Calculates outstanding balance from grand total and recorded payments.
  int calculateOutstandingBalanceCents({
    required int grandTotalCents,
    required List<InvoicePaymentRecord> payments,
  }) {
    final totalPaidCents = calculateTotalPaidCents(payments);
    return totalPaidCents >= grandTotalCents
        ? 0
        : grandTotalCents - totalPaidCents;
  }

  /// Determines invoice payment status from grand total and paid amount.
  InvoicePaymentStatus determinePaymentStatus({
    required int grandTotalCents,
    required int amountPaidCents,
  }) {
    if (amountPaidCents <= 0) {
      return InvoicePaymentStatus.unpaid;
    }
    if (amountPaidCents >= grandTotalCents) {
      return InvoicePaymentStatus.paid;
    }
    return InvoicePaymentStatus.partiallyPaid;
  }
}
