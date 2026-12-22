import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_stat_card.dart';
import '../../business/presentation/business_profile_controller.dart';
import '../../invoices/domain/invoice.dart';
import '../../invoices/presentation/invoices_controller.dart';
import '../../invoices/presentation/invoices_screen.dart';
import 'widgets/payment_form_dialog.dart';

/// Displays consolidated payment history across invoices and allows recording payments.
class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  Future<void> _recordPayment(
    BuildContext context,
    WidgetRef ref,
    List<Invoice> payableInvoices,
    String currencySymbol,
  ) async {
    if (payableInvoices.isEmpty) return;

    Invoice? selectedInvoice = payableInvoices.first;
    if (payableInvoices.length > 1) {
      selectedInvoice = await showDialog<Invoice>(
        context: context,
        builder: (context) => _SelectInvoiceForPaymentDialog(
          invoices: payableInvoices,
          currencySymbol: currencySymbol,
        ),
      );
    }

    if (selectedInvoice == null || !context.mounted) return;

    final input = await showRecordPaymentDialog(
      context: context,
      balanceDueCents: selectedInvoice.balanceDueCents,
      currencySymbol: currencySymbol,
      invoiceNumber: selectedInvoice.invoiceNumber,
    );
    if (input == null || !context.mounted) return;

    await ref.read(invoicesControllerProvider.notifier).recordPayment(
          invoiceId: selectedInvoice.id,
          amountCents: input.amountCents,
          method: input.method,
          paidAt: input.paidAt,
          note: input.note,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(invoicesControllerProvider);
    final currencySymbol = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile.currency.symbol),
    );

    final payableInvoices = state.invoices
        .where((inv) => inv.balanceDueCents > 0)
        .toList();

    final totalCollectedCents = state.invoices.fold<int>(
      0,
      (sum, inv) => sum + inv.amountPaidCents,
    );
    final totalOutstandingCents = state.invoices.fold<int>(
      0,
      (sum, inv) => sum + inv.balanceDueCents,
    );

    final allEntries = <_PaymentEntry>[
      for (final invoice in state.invoices)
        for (final payment in invoice.payments)
          _PaymentEntry(invoice: invoice, payment: payment),
    ]..sort((a, b) => b.payment.paidAt.compareTo(a.payment.paidAt));

    return AppScaffold(
      title: 'Payments',
      actions: [
        if (payableInvoices.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingMd),
            child: AppButton(
              label: 'Record Payment',
              icon: Icons.add,
              isLoading: state.isSubmitting,
              onPressed: () => _recordPayment(
                context,
                ref,
                payableInvoices,
                currencySymbol,
              ),
            ),
          ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.successMessage != null) ...[
              AppMessageBanner.success(
                message: state.successMessage!,
                onDismiss: () =>
                    ref.read(invoicesControllerProvider.notifier).clearMessages(),
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            if (state.errorMessage != null) ...[
              AppMessageBanner.error(
                message: state.errorMessage!,
                onDismiss: () =>
                    ref.read(invoicesControllerProvider.notifier).clearMessages(),
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= AppConstants.mobileBreakpoint;
                final cards = [
                  AppStatCard(
                    label: 'Total Collected',
                    value: AppFormatters.currencyFromCents(
                      totalCollectedCents,
                      symbol: currencySymbol,
                    ),
                    icon: Icons.payments_outlined,
                    iconColor: AppColors.success,
                  ),
                  AppStatCard(
                    label: 'Outstanding Balance',
                    value: AppFormatters.currencyFromCents(
                      totalOutstandingCents,
                      symbol: currencySymbol,
                    ),
                    icon: Icons.account_balance_wallet_outlined,
                    iconColor: AppColors.warning,
                  ),
                  AppStatCard(
                    label: 'Payments Recorded',
                    value: '${allEntries.length}',
                    icon: Icons.receipt_long_outlined,
                    iconColor: AppColors.primary,
                  ),
                ];

                if (isWide) {
                  return Row(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        Expanded(child: cards[i]),
                        if (i < cards.length - 1)
                          const SizedBox(width: AppConstants.spacingMd),
                      ],
                    ],
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      cards[i],
                      if (i < cards.length - 1)
                        const SizedBox(height: AppConstants.spacingSm),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: AppConstants.spacingMd),
            AppCard(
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
                  if (allEntries.isEmpty)
                    AppEmptyState(
                      icon: Icons.payments_outlined,
                      title: 'No payments recorded yet',
                      subtitle: payableInvoices.isEmpty
                          ? 'Create an invoice first, then record payments here.'
                          : 'Record a full or partial payment against an invoice.',
                      action: payableInvoices.isNotEmpty
                          ? AppButton(
                              label: 'Record Payment',
                              icon: Icons.add,
                              onPressed: () => _recordPayment(
                                context,
                                ref,
                                payableInvoices,
                                currencySymbol,
                              ),
                            )
                          : null,
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: allEntries.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final entry = allEntries[index];
                        final invoice = entry.invoice;
                        final payment = entry.payment;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () =>
                              context.go(AppRoutes.invoiceDetail(invoice.id)),
                          leading: const Icon(
                            Icons.check_circle_outline,
                            color: AppColors.success,
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${AppFormatters.currencyFromCents(payment.amountCents, symbol: currencySymbol)} · ${payment.method}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              invoiceStatusBadge(invoice.paymentStatus),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                '${invoice.invoiceNumber} (${invoice.customerNameSnapshot}) · ${AppFormatters.shortDate(payment.paidAt)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                'Payment ID: ${payment.id} · Invoice ID: ${payment.invoiceId}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (payment.note != null &&
                                  payment.note!.isNotEmpty)
                                Text(
                                  payment.note!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                            ],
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

class _PaymentEntry {
  const _PaymentEntry({
    required this.invoice,
    required this.payment,
  });

  final Invoice invoice;
  final InvoicePaymentRecord payment;
}

class _SelectInvoiceForPaymentDialog extends StatefulWidget {
  const _SelectInvoiceForPaymentDialog({
    required this.invoices,
    required this.currencySymbol,
  });

  final List<Invoice> invoices;
  final String currencySymbol;

  @override
  State<_SelectInvoiceForPaymentDialog> createState() =>
      _SelectInvoiceForPaymentDialogState();
}

class _SelectInvoiceForPaymentDialogState
    extends State<_SelectInvoiceForPaymentDialog> {
  late Invoice _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.invoices.first;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: const Text('Select Invoice'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AppDropdownField<Invoice>(
          label: 'Invoice',
          value: _selected,
          items: widget.invoices
              .map(
                (inv) => DropdownMenuItem<Invoice>(
                  value: inv,
                  child: Text(
                    '${inv.invoiceNumber} · ${inv.customerNameSnapshot} (${AppFormatters.currencyFromCents(inv.balanceDueCents, symbol: widget.currencySymbol)} due)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selected = value);
            }
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
