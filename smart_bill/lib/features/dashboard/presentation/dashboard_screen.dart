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
import '../../business/presentation/business_profile_controller.dart';
import '../domain/dashboard_summary.dart';
import 'dashboard_provider.dart';

/// Main dashboard screen showing billing metrics, collection progress,
/// quick actions, and recent invoices.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final businessProfile = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile),
    );
    final currencySymbol = businessProfile.currency.symbol;

    return AppScaffold(
      title: 'Dashboard',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppConstants.spacingMd),
          child: AppButton(
            label: 'New Invoice',
            icon: Icons.add,
            onPressed: () => context.go(AppRoutes.invoiceNew),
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
                onPressed: () => context.go(AppRoutes.invoiceNew),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OverviewBanner(
                  businessName: businessProfile.businessName,
                  summary: summary,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                _MetricsGrid(
                  summary: summary,
                  currencySymbol: currencySymbol,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                _CollectionProgressCard(summary: summary),
                const SizedBox(height: AppConstants.spacingMd),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 900;
                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _RecentInvoicesSection(
                              invoices: summary.recentInvoices,
                              currencySymbol: currencySymbol,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          const Expanded(
                            flex: 2,
                            child: _QuickActionsCard(),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _RecentInvoicesSection(
                          invoices: summary.recentInvoices,
                          currencySymbol: currencySymbol,
                        ),
                        const SizedBox(height: AppConstants.spacingMd),
                        const _QuickActionsCard(),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OverviewBanner extends StatelessWidget {
  const _OverviewBanner({
    required this.businessName,
    required this.summary,
  });

  final String businessName;
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= AppConstants.mobileBreakpoint;

    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF2563EB),
            Color(0xFF3B82F6),
          ],
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: Flex(
        direction: isWide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment:
            isWide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                businessName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Billing Overview · ${AppFormatters.shortDate(DateTime.now())}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
          if (!isWide) const SizedBox(height: AppConstants.spacingSm),
          Wrap(
            spacing: AppConstants.spacingSm,
            runSpacing: AppConstants.spacingXs,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                ),
                onPressed: () => context.go(AppRoutes.invoiceNew),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Create Invoice'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.55)),
                ),
                onPressed: () => context.go(AppRoutes.payments),
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('Payments'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.summary,
    required this.currencySymbol,
  });

  final DashboardSummary summary;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      AppStatCard(
        label: 'Total Sales',
        value: AppFormatters.currency(
          summary.totalSales,
          symbol: currencySymbol,
        ),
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
        value: AppFormatters.currency(
          summary.outstandingAmount,
          symbol: currencySymbol,
        ),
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

class _CollectionProgressCard extends StatelessWidget {
  const _CollectionProgressCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = summary.totalSales;
    final collected = (total - summary.outstandingAmount).clamp(0.0, total);
    final ratio = total > 0 ? (collected / total).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).round();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Collection Progress',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$percent% collected',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.background,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentInvoicesSection extends StatelessWidget {
  const _RecentInvoicesSection({
    required this.invoices,
    required this.currencySymbol,
  });

  final List<RecentInvoiceItem> invoices;
  final String currencySymbol;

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
                final isNarrow = MediaQuery.sizeOf(context).width <
                    AppConstants.mobileBreakpoint;
                final statusColor = _statusColor(invoice.status);

                return ListTile(
                  onTap: () => context.go(AppRoutes.invoiceDetail(invoice.id)),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                    vertical: AppConstants.spacingXs,
                  ),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusSm),
                    ),
                    child: Icon(
                      Icons.receipt_outlined,
                      size: 18,
                      color: statusColor,
                    ),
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
                              AppFormatters.currency(
                                invoice.amount,
                                symbol: currencySymbol,
                              ),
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
                              AppFormatters.currency(
                                invoice.amount,
                                symbol: currencySymbol,
                              ),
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

  Color _statusColor(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.paid:
        return AppColors.success;
      case InvoiceStatus.partiallyPaid:
        return AppColors.info;
      case InvoiceStatus.unpaid:
        return AppColors.warning;
      case InvoiceStatus.overdue:
        return AppColors.error;
    }
  }

  Widget _statusBadge(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.paid:
        return AppStatusBadge.paid();
      case InvoiceStatus.partiallyPaid:
        return AppStatusBadge.partiallyPaid();
      case InvoiceStatus.unpaid:
        return AppStatusBadge.unpaid();
      case InvoiceStatus.overdue:
        return AppStatusBadge.overdue();
    }
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Text(
              'Quick Actions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const Divider(),
          _QuickActionTile(
            icon: Icons.post_add_outlined,
            color: AppColors.primary,
            title: 'Create New Invoice',
            subtitle: 'Bill a customer with taxes & discounts',
            onTap: () => context.go(AppRoutes.invoiceNew),
          ),
          const Divider(),
          _QuickActionTile(
            icon: Icons.payments_outlined,
            color: AppColors.success,
            title: 'Record Payment',
            subtitle: 'Track full or partial payments',
            onTap: () => context.go(AppRoutes.payments),
          ),
          const Divider(),
          _QuickActionTile(
            icon: Icons.person_add_alt_1_outlined,
            color: AppColors.indigoAccent,
            title: 'Add Customer',
            subtitle: 'Save client billing details',
            onTap: () => context.go(AppRoutes.customerNew),
          ),
          const Divider(),
          _QuickActionTile(
            icon: Icons.add_box_outlined,
            color: AppColors.warning,
            title: 'Add Product',
            subtitle: 'Update catalog items and rates',
            onTap: () => context.go(AppRoutes.productNew),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 18,
        color: AppColors.textSecondary,
      ),
    );
  }
}
