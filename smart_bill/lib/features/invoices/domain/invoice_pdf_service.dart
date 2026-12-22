import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/formatters.dart';
import '../../business/domain/business_profile.dart';
import '../../customers/domain/customer.dart';
import 'invoice.dart';

/// Generates clean, snapshot-based PDF documents for issued [Invoice] records.
class InvoicePdfService {
  const InvoicePdfService();

  /// Builds a PDF document in memory from saved invoice snapshots and business info.
  Future<Uint8List> generateInvoicePdf({
    required Invoice invoice,
    required BusinessProfile businessProfile,
    Customer? customer,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) async {
    final doc = pw.Document(
      title: 'Invoice ${invoice.invoiceNumber}',
      author: businessProfile.businessName,
    );

    final currencySymbol = businessProfile.currency.symbol;
    final logoImage = _tryDecodeLogo(businessProfile.logoBytes);
    final statusLabel = _statusLabel(invoice.paymentStatus);
    final statusColors = _statusColors(invoice.paymentStatus);
    final customerAddress = customer?.address.trim() ?? '';

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(
            businessProfile: businessProfile,
            logoImage: logoImage,
            invoice: invoice,
            statusLabel: statusLabel,
            statusTextColor: statusColors.$1,
            statusBgColor: statusColors.$2,
          ),
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey300, thickness: 1),
          pw.SizedBox(height: 16),
          _buildPartiesAndDates(
            invoice: invoice,
            customerAddress: customerAddress,
            currencySymbol: currencySymbol,
          ),
          pw.SizedBox(height: 24),
          _buildItemsTable(
            invoice: invoice,
            currencySymbol: currencySymbol,
          ),
          pw.SizedBox(height: 20),
          _buildTotalsSection(
            invoice: invoice,
            businessProfile: businessProfile,
            currencySymbol: currencySymbol,
          ),
        ],
        footer: (context) => _buildFooter(
          businessName: businessProfile.businessName,
          pageNumber: context.pageNumber,
          pagesCount: context.pagesCount,
        ),
      ),
    );

    return doc.save();
  }

  pw.MemoryImage? _tryDecodeLogo(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  pw.Widget _buildHeader({
    required BusinessProfile businessProfile,
    required pw.MemoryImage? logoImage,
    required Invoice invoice,
    required String statusLabel,
    required PdfColor statusTextColor,
    required PdfColor statusBgColor,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logoImage != null) ...[
                pw.Container(
                  width: 52,
                  height: 52,
                  decoration: pw.BoxDecoration(
                    borderRadius: pw.BorderRadius.circular(6),
                    border: pw.Border.all(color: PdfColors.grey300),
                  ),
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      businessProfile.businessName,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey900,
                      ),
                    ),
                    if (businessProfile.address.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        businessProfile.address,
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                    if (businessProfile.phone.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Phone: ${businessProfile.phone}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                    if (businessProfile.email.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Email: ${businessProfile.email}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 16),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'INVOICE',
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo700,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              invoice.invoiceNumber,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey800,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: pw.BoxDecoration(
                color: statusBgColor,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Text(
                statusLabel,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: statusTextColor,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildPartiesAndDates({
    required Invoice invoice,
    required String customerAddress,
    required String currencySymbol,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'BILL TO',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey600,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                invoice.customerNameSnapshot,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey900,
                ),
              ),
              if (customerAddress.isNotEmpty) ...[
                pw.SizedBox(height: 3),
                pw.Text(
                  customerAddress,
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(width: 24),
        pw.Container(
          width: 200,
          child: pw.Column(
            children: [
              _metaRow(
                'Invoice Date',
                AppFormatters.shortDate(invoice.invoiceDate),
              ),
              pw.SizedBox(height: 4),
              _metaRow(
                'Due Date',
                AppFormatters.shortDate(invoice.dueDate),
              ),
              pw.SizedBox(height: 4),
              _metaRow(
                'Balance Due',
                AppFormatters.currencyFromCents(
                  invoice.balanceDueCents,
                  symbol: currencySymbol,
                ),
                isBold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _metaRow(String label, String value, {bool isBold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: PdfColors.grey900,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildItemsTable({
    required Invoice invoice,
    required String currencySymbol,
  }) {
    final headers = ['Product', 'Qty', 'Unit Price', 'Item Total'];
    final data = invoice.items.map((item) {
      return [
        '${item.productNameSnapshot} (${item.unitSnapshot})',
        '${item.quantity}',
        AppFormatters.currencyFromCents(
          item.unitPriceCentsSnapshot,
          symbol: currencySymbol,
        ),
        AppFormatters.currencyFromCents(
          item.itemTotalCents,
          symbol: currencySymbol,
        ),
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColors.indigo700,
      ),
      cellStyle: const pw.TextStyle(
        fontSize: 10,
        color: PdfColors.grey900,
      ),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(4),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(2),
      },
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerRight,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
      },
    );
  }

  pw.Widget _buildTotalsSection({
    required Invoice invoice,
    required BusinessProfile businessProfile,
    required String currencySymbol,
  }) {
    final taxRateLabel =
        (invoice.taxRateBasisPoints / 100).toStringAsFixed(
          invoice.taxRateBasisPoints % 100 == 0 ? 0 : 2,
        );
    final taxTitle =
        '${businessProfile.taxLabel} ($taxRateLabel%)';

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Container(
          width: 230,
          child: pw.Column(
            children: [
              _totalRow(
                'Subtotal',
                AppFormatters.currencyFromCents(
                  invoice.subtotalCents,
                  symbol: currencySymbol,
                ),
              ),
              pw.SizedBox(height: 4),
              _totalRow(
                'Discount',
                '-${AppFormatters.currencyFromCents(invoice.discountCents, symbol: currencySymbol)}',
              ),
              pw.SizedBox(height: 4),
              _totalRow(
                invoice.taxEnabled ? taxTitle : '${businessProfile.taxLabel} (0%)',
                AppFormatters.currencyFromCents(
                  invoice.taxCents,
                  symbol: currencySymbol,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Divider(color: PdfColors.grey400),
              pw.SizedBox(height: 6),
              _totalRow(
                'Grand Total',
                AppFormatters.currencyFromCents(
                  invoice.grandTotalCents,
                  symbol: currencySymbol,
                ),
                isBold: true,
              ),
              pw.SizedBox(height: 4),
              _totalRow(
                'Amount Paid',
                AppFormatters.currencyFromCents(
                  invoice.amountPaidCents,
                  symbol: currencySymbol,
                ),
              ),
              pw.SizedBox(height: 4),
              _totalRow(
                'Balance Due',
                AppFormatters.currencyFromCents(
                  invoice.balanceDueCents,
                  symbol: currencySymbol,
                ),
                isBold: true,
                valueColor: PdfColors.indigo700,
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _totalRow(
    String label,
    String value, {
    bool isBold = false,
    PdfColor? valueColor,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: isBold ? PdfColors.grey900 : PdfColors.grey700,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: valueColor ?? PdfColors.grey900,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildFooter({
    required String businessName,
    required int pageNumber,
    required int pagesCount,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Thank you for your business - $businessName',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.Text(
            'Page $pageNumber of $pagesCount',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  String _statusLabel(InvoicePaymentStatus status) {
    switch (status) {
      case InvoicePaymentStatus.paid:
        return 'Paid';
      case InvoicePaymentStatus.unpaid:
        return 'Unpaid';
      case InvoicePaymentStatus.partiallyPaid:
        return 'Partially Paid';
      case InvoicePaymentStatus.overdue:
        return 'Overdue';
    }
  }

  (PdfColor, PdfColor) _statusColors(InvoicePaymentStatus status) {
    switch (status) {
      case InvoicePaymentStatus.paid:
        return (PdfColors.green800, PdfColors.green100);
      case InvoicePaymentStatus.unpaid:
        return (PdfColors.amber900, PdfColors.amber100);
      case InvoicePaymentStatus.partiallyPaid:
        return (PdfColors.blue800, PdfColors.blue100);
      case InvoicePaymentStatus.overdue:
        return (PdfColors.red800, PdfColors.red100);
    }
  }
}
