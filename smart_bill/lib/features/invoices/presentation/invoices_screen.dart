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
import '../../../core/widgets/app_error_widget.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_status_badge.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../business/presentation/business_profile_controller.dart';
import '../domain/invoice.dart';
import 'invoice_creation_controller.dart';
import 'invoices_controller.dart';

/// Invoices listing screen with Create Invoice action and responsive view.
class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  void _openCreateInvoice(BuildContext context, WidgetRef ref) {
    ref.read(invoicesControllerProvider.notifier).clearMessages();
    ref.read(invoiceCreationControllerProvider.notifier).resetDraft();
    context.go(AppRoutes.invoiceNew);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(invoicesControllerProvider);
    final currencySymbol = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile.currency.symbol),
    );

    return AppScaffold(
      title: 'Invoices',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppConstants.spacingMd),
          child: AppButton(
            label: 'New Invoice',
            icon: Icons.add,
            onPressed: () => _openCreateInvoice(context, ref),
          ),
        ),
      ],
      body: state.isLoading && state.invoices.isEmpty
          ? const LoadingIndicator(message: 'Loading invoices...')
          : state.errorMessage != null && state.invoices.isEmpty
              ? AppErrorWidget(
                  message: state.errorMessage!,
                  onRetry: () => ref
                      .read(invoicesControllerProvider.notifier)
                      .loadInvoices(),
                )
              : Column(
                  children: [
                    if (state.successMessage != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingMd,
                          AppConstants.spacingMd,
                          AppConstants.spacingMd,
                          0,
                        ),
                        child: AppMessageBanner.success(
                          message: state.successMessage!,
                          onDismiss: () => ref
                              .read(invoicesControllerProvider.notifier)
                              .clearMessages(),
                        ),
                      ),
                    Expanded(
                      child: state.invoices.isEmpty
                          ? AppEmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: 'No invoices yet',
                              subtitle:
                                  'Create and manage customer invoices here.',
                              action: AppButton(
                                label: 'New Invoice',
                                icon: Icons.add,
                                onPressed: () =>
                                    _openCreateInvoice(context, ref),
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth >=
                                    AppConstants.mobileBreakpoint;

                                if (isWide) {
                                  return _InvoicesTable(
                                    invoices: state.invoices,
                                    currencySymbol: currencySymbol,
                                  );
                                }
                                return _InvoicesCardList(
                                  invoices: state.invoices,
                                  currencySymbol: currencySymbol,
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}

class _InvoicesCardList extends StatelessWidget {
  const _InvoicesCardList({
    required this.invoices,
    required this.currencySymbol,
  });

  final List<Invoice> invoices;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      itemCount: invoices.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppConstants.spacingSm),
      itemBuilder: (context, index) {
        final invoice = invoices[index];
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      invoice.invoiceNumber,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  _statusBadge(invoice.paymentStatus),
                ],
              ),
              const SizedBox(height: AppConstants.spacingXs),
              Text(
                invoice.customerNameSnapshot,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Issued ${AppFormatters.shortDate(invoice.invoiceDate)} · Due ${AppFormatters.shortDate(invoice.dueDate)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: ${AppFormatters.currencyFromCents(invoice.grandTotalCents, symbol: currencySymbol)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    'Due: ${AppFormatters.currencyFromCents(invoice.balanceDueCents, symbol: currencySymbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InvoicesTable extends StatelessWidget {
  const _InvoicesTable({
    required this.invoices,
    required this.currencySymbol,
  });

  final List<Invoice> invoices;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: AppCard(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth - (AppConstants.spacingMd * 2),
                ),
                child: DataTable(
                  columnSpacing: 24,
                  horizontalMargin: 16,
                  columns: const [
                    DataColumn(label: Text('Invoice #')),
                    DataColumn(label: Text('Customer')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Due Date')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Balance Due')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: invoices.map((invoice) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            invoice.invoiceNumber,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text(invoice.customerNameSnapshot)),
                        DataCell(
                          Text(AppFormatters.shortDate(invoice.invoiceDate)),
                        ),
                        DataCell(
                          Text(AppFormatters.shortDate(invoice.dueDate)),
                        ),
                        DataCell(
                          Text(
                            AppFormatters.currencyFromCents(
                              invoice.grandTotalCents,
                              symbol: currencySymbol,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            AppFormatters.currencyFromCents(
                              invoice.balanceDueCents,
                              symbol: currencySymbol,
                            ),
                          ),
                        ),
                        DataCell(_statusBadge(invoice.paymentStatus)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Widget _statusBadge(InvoicePaymentStatus status) {
  switch (status) {
    case InvoicePaymentStatus.paid:
      return AppStatusBadge.paid();
    case InvoicePaymentStatus.unpaid:
    case InvoicePaymentStatus.partiallyPaid:
      return AppStatusBadge.unpaid();
    case InvoicePaymentStatus.overdue:
      return AppStatusBadge.overdue();
  }
}
