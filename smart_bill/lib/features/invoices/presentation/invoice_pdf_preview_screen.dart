import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../business/presentation/business_profile_controller.dart';
import '../../customers/presentation/customers_controller.dart';
import '../domain/invoice.dart';
import 'invoices_controller.dart';

/// Previews, prints, downloads (Web), and shares/saves (Mobile) an invoice PDF.
class InvoicePdfPreviewScreen extends ConsumerStatefulWidget {
  const InvoicePdfPreviewScreen({
    required this.invoiceId,
    super.key,
  });

  final String invoiceId;

  @override
  ConsumerState<InvoicePdfPreviewScreen> createState() =>
      _InvoicePdfPreviewScreenState();
}

class _InvoicePdfPreviewScreenState
    extends ConsumerState<InvoicePdfPreviewScreen> {
  bool _isSharing = false;

  Future<Uint8List> _buildPdfBytes(
    Invoice invoice,
    PdfPageFormat format,
  ) {
    final businessProfile = ref.read(
      businessProfileControllerProvider.select((s) => s.profile),
    );
    final customer = ref.read(
      customersControllerProvider.select((s) => s.findById(invoice.customerId)),
    );
    return ref.read(invoicePdfServiceProvider).generateInvoicePdf(
          invoice: invoice,
          businessProfile: businessProfile,
          customer: customer,
          pageFormat: format,
        );
  }

  Future<void> _shareOrDownloadPdf(Invoice invoice) async {
    setState(() => _isSharing = true);
    try {
      final bytes = await _buildPdfBytes(invoice, PdfPageFormat.a4);
      final shared = await Printing.sharePdf(
        bytes: bytes,
        filename: '${invoice.invoiceNumber}.pdf',
      );
      if (!shared && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF sharing is not available on this device.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to export PDF. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = ref.watch(
      invoicesControllerProvider.select((s) => s.findById(widget.invoiceId)),
    );

    return AppScaffold(
      title: invoice != null ? 'PDF · ${invoice.invoiceNumber}' : 'Invoice PDF',
      actions: [
        if (invoice != null)
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingMd),
            child: AppButton(
              label: kIsWeb ? 'Download PDF' : 'Share / Save',
              icon: kIsWeb ? Icons.download_outlined : Icons.share_outlined,
              isLoading: _isSharing,
              onPressed: () => _shareOrDownloadPdf(invoice),
            ),
          ),
      ],
      body: invoice == null
          ? AppEmptyState(
              icon: Icons.picture_as_pdf_outlined,
              title: 'Invoice not found',
              subtitle: 'This invoice could not be found.',
              action: AppButton(
                label: 'Back to Invoices',
                isOutlined: true,
                onPressed: () => context.go(AppRoutes.invoices),
              ),
            )
          : PdfPreview(
              build: (format) => _buildPdfBytes(invoice, format),
              pdfFileName: '${invoice.invoiceNumber}.pdf',
              allowPrinting: true,
              allowSharing: true,
              canChangeOrientation: false,
              canDebug: false,
              loadingWidget: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
    );
  }
}
