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

/// Invoices listing screen with search, status/date filters, and details navigation.
class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCreateInvoice() {
    ref.read(invoicesControllerProvider.notifier).clearMessages();
    ref.read(invoiceCreationControllerProvider.notifier).resetDraft();
    context.go(AppRoutes.invoiceNew);
  }

  void _openDetails(Invoice invoice) {
    ref.read(invoicesControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.invoiceDetail(invoice.id));
  }

  Future<void> _pickDateFilter(DateTime? current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ref.read(invoicesControllerProvider.notifier).setDateFilter(picked);
    }
  }

  void _clearAllFilters() {
    _searchController.clear();
    ref.read(invoicesControllerProvider.notifier).clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(invoicesControllerProvider);
    final currencySymbol = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile.currency.symbol),
    );
    final filtered = state.filteredInvoices;

    return AppScaffold(
      title: 'Invoices',
      actions: [
        if (MediaQuery.sizeOf(context).width >= AppConstants.mobileBreakpoint)
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: AppButton(
              label: 'Payments',
              icon: Icons.payments_outlined,
              isOutlined: true,
              onPressed: () {
                ref.read(invoicesControllerProvider.notifier).clearMessages();
                context.go(AppRoutes.payments);
              },
            ),
          )
        else
          IconButton(
            tooltip: 'Payments',
            icon: const Icon(Icons.payments_outlined),
            onPressed: () {
              ref.read(invoicesControllerProvider.notifier).clearMessages();
              context.go(AppRoutes.payments);
            },
          ),
        Padding(
          padding: const EdgeInsets.only(right: AppConstants.spacingMd),
          child: AppButton(
            label: 'New Invoice',
            icon: Icons.add,
            onPressed: _openCreateInvoice,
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.spacingMd,
                        AppConstants.spacingMd,
                        AppConstants.spacingMd,
                        AppConstants.spacingSm,
                      ),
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
                            const SizedBox(height: AppConstants.spacingSm),
                          ],
                          if (state.errorMessage != null) ...[
                            AppMessageBanner.error(
                              message: state.errorMessage!,
                              onDismiss: () => ref
                                  .read(invoicesControllerProvider.notifier)
                                  .clearMessages(),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                          ],
                          TextField(
                            controller: _searchController,
                            onChanged: (value) => ref
                                .read(invoicesControllerProvider.notifier)
                                .setSearchQuery(value),
                            decoration: InputDecoration(
                              hintText:
                                  'Search by invoice number or customer...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: state.searchQuery.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(Icons.close),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(
                                              invoicesControllerProvider
                                                  .notifier,
                                            )
                                            .setSearchQuery('');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          Wrap(
                            spacing: AppConstants.spacingSm,
                            runSpacing: AppConstants.spacingXs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _StatusFilterChip(
                                label: 'All',
                                selected: state.statusFilter == null,
                                onSelected: () => ref
                                    .read(invoicesControllerProvider.notifier)
                                    .setStatusFilter(null),
                              ),
                              _StatusFilterChip(
                                label: 'Paid',
                                selected: state.statusFilter ==
                                    InvoicePaymentStatus.paid,
                                onSelected: () => ref
                                    .read(invoicesControllerProvider.notifier)
                                    .setStatusFilter(InvoicePaymentStatus.paid),
                              ),
                              _StatusFilterChip(
                                label: 'Unpaid',
                                selected: state.statusFilter ==
                                    InvoicePaymentStatus.unpaid,
                                onSelected: () => ref
                                    .read(invoicesControllerProvider.notifier)
                                    .setStatusFilter(
                                      InvoicePaymentStatus.unpaid,
                                    ),
                              ),
                              _StatusFilterChip(
                                label: 'Partially Paid',
                                selected: state.statusFilter ==
                                    InvoicePaymentStatus.partiallyPaid,
                                onSelected: () => ref
                                    .read(invoicesControllerProvider.notifier)
                                    .setStatusFilter(
                                      InvoicePaymentStatus.partiallyPaid,
                                    ),
                              ),
                              InputChip(
                                avatar: const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  state.dateFilter != null
                                      ? AppFormatters.shortDate(
                                          state.dateFilter!,
                                        )
                                      : 'Filter Date',
                                ),
                                selected: state.dateFilter != null,
                                onPressed: () =>
                                    _pickDateFilter(state.dateFilter),
                                onDeleted: state.dateFilter != null
                                    ? () => ref
                                        .read(
                                          invoicesControllerProvider.notifier,
                                        )
                                        .setDateFilter(null)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? state.invoices.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.receipt_long_outlined,
                                  title: 'No invoices yet',
                                  subtitle:
                                      'Create and manage customer invoices here.',
                                  action: AppButton(
                                    label: 'New Invoice',
                                    icon: Icons.add,
                                    onPressed: _openCreateInvoice,
                                  ),
                                )
                              : AppEmptyState(
                                  icon: Icons.filter_list_off_outlined,
                                  title: 'No matching invoices',
                                  subtitle:
                                      'Try adjusting your search or filter criteria.',
                                  action: AppButton(
                                    label: 'Clear Filters',
                                    isOutlined: true,
                                    onPressed: _clearAllFilters,
                                  ),
                                )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth >=
                                    AppConstants.mobileBreakpoint;

                                if (isWide) {
                                  return _InvoicesTable(
                                    invoices: filtered,
                                    currencySymbol: currencySymbol,
                                    onOpenDetails: _openDetails,
                                  );
                                }
                                return _InvoicesCardList(
                                  invoices: filtered,
                                  currencySymbol: currencySymbol,
                                  onOpenDetails: _openDetails,
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _InvoicesCardList extends StatelessWidget {
  const _InvoicesCardList({
    required this.invoices,
    required this.currencySymbol,
    required this.onOpenDetails,
  });

  final List<Invoice> invoices;
  final String currencySymbol;
  final void Function(Invoice) onOpenDetails;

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
          onTap: () => onOpenDetails(invoice),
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
                  invoiceStatusBadge(invoice.paymentStatus),
                ],
              ),
              const SizedBox(height: AppConstants.spacingXs),
              Text(
                invoice.customerNameSnapshot,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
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
              Wrap(
                spacing: AppConstants.spacingMd,
                runSpacing: 4,
                children: [
                  Text(
                    'Total: ${AppFormatters.currencyFromCents(invoice.grandTotalCents, symbol: currencySymbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Paid: ${AppFormatters.currencyFromCents(invoice.amountPaidCents, symbol: currencySymbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Balance: ${AppFormatters.currencyFromCents(invoice.balanceDueCents, symbol: currencySymbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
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
    required this.onOpenDetails,
  });

  final List<Invoice> invoices;
  final String currencySymbol;
  final void Function(Invoice) onOpenDetails;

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
                  showCheckboxColumn: false,
                  columnSpacing: 20,
                  horizontalMargin: 16,
                  columns: const [
                    DataColumn(label: Text('Invoice #')),
                    DataColumn(label: Text('Customer')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Due Date')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Paid')),
                    DataColumn(label: Text('Balance Due')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: invoices.map((invoice) {
                    return DataRow(
                      onSelectChanged: (_) => onOpenDetails(invoice),
                      cells: [
                        DataCell(
                          Text(
                            invoice.invoiceNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(invoice.customerNameSnapshot),
                        ),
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
                              invoice.amountPaidCents,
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
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(invoiceStatusBadge(invoice.paymentStatus)),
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

/// Shared status badge mapper for [InvoicePaymentStatus].
Widget invoiceStatusBadge(InvoicePaymentStatus status) {
  switch (status) {
    case InvoicePaymentStatus.paid:
      return AppStatusBadge.paid();
    case InvoicePaymentStatus.unpaid:
      return AppStatusBadge.unpaid();
    case InvoicePaymentStatus.partiallyPaid:
      return AppStatusBadge.partiallyPaid();
    case InvoicePaymentStatus.overdue:
      return AppStatusBadge.overdue();
  }
}
