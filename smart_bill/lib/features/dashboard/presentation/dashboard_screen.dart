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
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_stat_card.dart';
import '../../../core/widgets/app_status_badge.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../domain/dashboard_summary.dart';
import 'dashboard_provider.dart';

/// Main dashboard screen showing billing metrics and recent invoices.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);

    return AppScaffold(
      title: 'Dashboard',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppConstants.spacingMd),
          child: AppButton(
            label: 'New Invoice',
            icon: Icons.add,
            onPressed: () => context.go(AppRoutes.invoices),
          ),
        ),
      ],
      body: dashboardAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading dashboard...'),
        error: (error, _) => AppErrorWidget(
          message: error.toString(),
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (summary) {
          if (summary.isEmpty) {
            return AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No billing activity yet',
              subtitle:
                  'Create your first customer and invoice to see sales metrics here.',
              action: AppButton(
                label: 'Create Invoice',
                icon: Icons.add,
                onPressed: () => context.go(AppRoutes.invoices),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricsGrid(summary: summary),
                const SizedBox(height: AppConstants.spacingLg),
                _RecentInvoicesSection(invoices: summary.recentInvoices),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      AppStatCard(
        label: 'Total Sales',
        value: AppFormatters.currency(summary.totalSales),
        icon: Icons.payments_outlined,
        iconColor: AppColors.primary,
      ),
      AppStatCard(
        label: 'Total Invoices',
        value: '${summary.totalInvoices}',
        icon: Icons.receipt_long_outlined,
        iconColor: AppColors.indigoAccent,
      ),
      AppStatCard(
        label: 'Paid Invoices',
        value: '${summary.paidInvoices}',
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
      ),
      AppStatCard(
        label: 'Unpaid Invoices',
        value: '${summary.unpaidInvoices}',
        icon: Icons.schedule_outlined,
        iconColor: AppColors.warning,
      ),
      AppStatCard(
        label: 'Outstanding Amount',
        value: AppFormatters.currency(summary.outstandingAmount),
        icon: Icons.account_balance_wallet_outlined,
        iconColor: AppColors.error,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= AppConstants.tabletBreakpoint
            ? 5
            : width >= AppConstants.mobileBreakpoint
                ? 3
                : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: AppConstants.spacingMd,
            mainAxisSpacing: AppConstants.spacingMd,
            mainAxisExtent: width >= AppConstants.mobileBreakpoint ? 120 : 132,
          ),
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }
}

class _RecentInvoicesSection extends StatelessWidget {
  const _RecentInvoicesSection({required this.invoices});

  final List<RecentInvoiceItem> invoices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingMd,
              vertical: AppConstants.spacingMd,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Recent Invoices',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.invoices),
                  child: const Text('View all'),
                ),
              ],
            ),
          ),
          const Divider(),
          if (invoices.isEmpty)
            const AppEmptyState(
              icon: Icons.receipt_outlined,
              title: 'No recent invoices',
              subtitle: 'New invoices will appear here once created.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: invoices.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final invoice = invoices[index];
                final isNarrow =
                    MediaQuery.sizeOf(context).width < AppConstants.mobileBreakpoint;
                return ListTile(
                  onTap: () => context.go(AppRoutes.invoices),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                    vertical: AppConstants.spacingXs,
                  ),
                  title: Text(
                    '${invoice.invoiceNumber} · ${invoice.customerName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    AppFormatters.shortDate(invoice.date),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: isNarrow
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppFormatters.currency(invoice.amount),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _statusBadge(invoice.status),
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppFormatters.currency(invoice.amount),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppConstants.spacingMd),
                            _statusBadge(invoice.status),
                          ],
                        ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _statusBadge(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.paid:
        return AppStatusBadge.paid();
      case InvoiceStatus.unpaid:
        return AppStatusBadge.unpaid();
      case InvoiceStatus.overdue:
        return AppStatusBadge.overdue();
    }
  }
}
