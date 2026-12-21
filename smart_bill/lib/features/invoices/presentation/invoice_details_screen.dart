import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../business/presentation/business_profile_controller.dart';
import '../domain/invoice.dart';
import 'invoices_controller.dart';
import 'invoices_screen.dart';
import 'widgets/record_payment_dialog.dart';

/// Displays full invoice information, line items, totals, actions, and payment history.
class InvoiceDetailsScreen extends ConsumerStatefulWidget {
  const InvoiceDetailsScreen({
    required this.invoiceId,
    super.key,
  });

  final String invoiceId;

  @override
  ConsumerState<InvoiceDetailsScreen> createState() =>
      _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends ConsumerState<InvoiceDetailsScreen> {
  final _paymentHistoryKey = GlobalKey();

  Future<void> _recordPayment(Invoice invoice, String currencySymbol) async {
    final input = await showRecordPaymentDialog(
      context: context,
      balanceDueCents: invoice.balanceDueCents,
      currencySymbol: currencySymbol,
    );
    if (input == null || !mounted) return;

    await ref.read(invoicesControllerProvider.notifier).recordPayment(
          invoiceId: invoice.id,
          amountCents: input.amountCents,
          method: input.method,
          note: input.note,
        );
  }

  void _viewPdf(Invoice invoice, String businessName, String currencySymbol) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('PDF Preview · ${invoice.invoiceNumber}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                businessName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: AppConstants.spacingXs),
              Text('Bill To: ${invoice.customerNameSnapshot}'),
              Text(
                'Issued: ${AppFormatters.shortDate(invoice.invoiceDate)} · Due: ${AppFormatters.shortDate(invoice.dueDate)}',
              ),
              const Divider(height: AppConstants.spacingLg),
              ...invoice.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item.productNameSnapshot} (${item.quantity} × ${AppFormatters.currencyFromCents(item.unitPriceCentsSnapshot, symbol: currencySymbol)})',
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      Text(
                        AppFormatters.currencyFromCents(
                          item.itemTotalCents,
                          symbol: currencySymbol,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: AppConstants.spacingLg),
              _AmountRow(
                label: 'Grand Total',
                value: AppFormatters.currencyFromCents(
                  invoice.grandTotalCents,
                  symbol: currencySymbol,
                ),
                isBold: true,
              ),
              const SizedBox(height: 4),
              _AmountRow(
                label: 'Amount Paid',
                value: AppFormatters.currencyFromCents(
                  invoice.amountPaidCents,
                  symbol: currencySymbol,
                ),
              ),
              const SizedBox(height: 4),
              _AmountRow(
                label: 'Balance Due',
                value: AppFormatters.currencyFromCents(
                  invoice.balanceDueCents,
                  symbol: currencySymbol,
                ),
                isBold: true,
                highlightColor: AppColors.primary,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _scrollToPaymentHistory() {
    final target = _paymentHistoryKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 200),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(invoicesControllerProvider);
    final businessProfile = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile),
    );
    final currencySymbol = businessProfile.currency.symbol;
    final invoice = state.findById(widget.invoiceId);

    return AppScaffold(
      title: invoice != null ? invoice.invoiceNumber : 'Invoice Details',
      body: state.isLoading && invoice == null
          ? const LoadingIndicator(message: 'Loading invoice...')
          : invoice == null
              ? AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Invoice not found',
              subtitle: 'This invoice could not be found.',
              action: AppButton(
                label: 'Back to Invoices',
                isOutlined: true,
                onPressed: () => context.go(AppRoutes.invoices),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.successMessage != null) ...[
                    AppMessageBanner.success(
                      message: state.successMessage!,
                      onDismiss: () => ref
                          .read(invoicesControllerProvider.notifier)
                          .clearMessages(),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                  ],
                  if (state.errorMessage != null) ...[
                    AppMessageBanner.error(
                      message: state.errorMessage!,
                      onDismiss: () => ref
                          .read(invoicesControllerProvider.notifier)
                          .clearMessages(),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                  ],
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    invoice.invoiceNumber,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Customer: ${invoice.customerNameSnapshot} (${invoice.customerId})',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            invoiceStatusBadge(invoice.paymentStatus),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spacingMd),
                        Wrap(
                          spacing: AppConstants.spacingLg,
                          runSpacing: AppConstants.spacingSm,
                          children: [
                            _MetaItem(
                              label: 'Invoice Date',
                              value: AppFormatters.shortDate(
                                invoice.invoiceDate,
                              ),
                            ),
                            _MetaItem(
                              label: 'Due Date',
                              value: AppFormatters.shortDate(invoice.dueDate),
                            ),
                            _MetaItem(
                              label: 'Grand Total',
                              value: AppFormatters.currencyFromCents(
                                invoice.grandTotalCents,
                                symbol: currencySymbol,
                              ),
                            ),
                            _MetaItem(
                              label: 'Balance Due',
                              value: AppFormatters.currencyFromCents(
                                invoice.balanceDueCents,
                                symbol: currencySymbol,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spacingLg),
                        Wrap(
                          spacing: AppConstants.spacingSm,
                          runSpacing: AppConstants.spacingSm,
                          children: [
                            AppButton(
                              label: 'View PDF',
                              icon: Icons.picture_as_pdf_outlined,
                              isOutlined: true,
                              onPressed: () => _viewPdf(
                                invoice,
                                businessProfile.businessName,
                                currencySymbol,
                              ),
                            ),
                            if (invoice.balanceDueCents > 0)
                              AppButton(
                                label: 'Record Payment',
                                icon: Icons.payments_outlined,
                                isLoading: state.isSubmitting,
                                onPressed: () =>
                                    _recordPayment(invoice, currencySymbol),
                              ),
                            AppButton(
                              label: 'View Payment History',
                              icon: Icons.history_outlined,
                              isOutlined: true,
                              onPressed: _scrollToPaymentHistory,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invoice Items',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spacingSm),
                        const Divider(),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: invoice.items.length,
                          separatorBuilder: (_, __) => const Divider(),
                          itemBuilder: (context, index) {
                            final item = invoice.items[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                item.productNameSnapshot,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${item.quantity} × ${AppFormatters.currencyFromCents(item.unitPriceCentsSnapshot, symbol: currencySymbol)} / ${item.unitSnapshot}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              trailing: Text(
                                AppFormatters.currencyFromCents(
                                  item.itemTotalCents,
                                  symbol: currencySymbol,
                                ),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                        const Divider(),
                        const SizedBox(height: AppConstants.spacingMd),
                        _AmountRow(
                          label: 'Subtotal',
                          value: AppFormatters.currencyFromCents(
                            invoice.subtotalCents,
                            symbol: currencySymbol,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spacingXs),
                        _AmountRow(
                          label: 'Discount',
                          value:
                              '-${AppFormatters.currencyFromCents(invoice.discountCents, symbol: currencySymbol)}',
                        ),
                        if (invoice.taxEnabled) ...[
                          const SizedBox(height: AppConstants.spacingXs),
                          _AmountRow(
                            label:
                                'Tax (${(invoice.taxRateBasisPoints / 100).toStringAsFixed(invoice.taxRateBasisPoints % 100 == 0 ? 0 : 2)}%)',
                            value: AppFormatters.currencyFromCents(
                              invoice.taxCents,
                              symbol: currencySymbol,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppConstants.spacingSm),
                        const Divider(),
                        const SizedBox(height: AppConstants.spacingSm),
                        _AmountRow(
                          label: 'Grand Total',
                          value: AppFormatters.currencyFromCents(
                            invoice.grandTotalCents,
                            symbol: currencySymbol,
                          ),
                          isBold: true,
                        ),
                        const SizedBox(height: AppConstants.spacingXs),
                        _AmountRow(
                          label: 'Amount Paid',
                          value: AppFormatters.currencyFromCents(
                            invoice.amountPaidCents,
                            symbol: currencySymbol,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spacingXs),
                        _AmountRow(
                          label: 'Balance Due',
                          value: AppFormatters.currencyFromCents(
                            invoice.balanceDueCents,
                            symbol: currencySymbol,
                          ),
                          isBold: true,
                          highlightColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  AppCard(
                    key: _paymentHistoryKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment History',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spacingSm),
                        const Divider(),
                        if (invoice.payments.isEmpty)
                          const AppEmptyState(
                            icon: Icons.payments_outlined,
                            title: 'No payments recorded yet',
                            subtitle:
                                'Use Record Payment above when the customer pays.',
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: invoice.payments.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              final payment = invoice.payments[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.success,
                                ),
                                title: Text(
                                  '${AppFormatters.currencyFromCents(payment.amountCents, symbol: currencySymbol)} · ${payment.method}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  payment.note != null
                                      ? '${AppFormatters.shortDate(payment.paidAt)} · ${payment.note}'
                                      : AppFormatters.shortDate(payment.paidAt),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.highlightColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: highlightColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
