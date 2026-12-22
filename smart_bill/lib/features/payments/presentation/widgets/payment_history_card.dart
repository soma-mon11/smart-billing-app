import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../invoices/domain/invoice.dart';

/// Displays recorded payment history for an invoice.
class PaymentHistoryCard extends StatelessWidget {
  const PaymentHistoryCard({
    required this.payments,
    required this.currencySymbol,
    super.key,
  });

  final List<InvoicePaymentRecord> payments;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Payment History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (payments.isNotEmpty)
                Text(
                  '${payments.length} ${payments.length == 1 ? 'payment' : 'payments'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm),
          const Divider(),
          if (payments.isEmpty)
            const AppEmptyState(
              icon: Icons.payments_outlined,
              title: 'No payments recorded yet',
              subtitle: 'Use Record Payment above when the customer pays.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: payments.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final payment = payments[index];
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
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '${AppFormatters.shortDate(payment.paidAt)} · ID: ${payment.id} · Invoice: ${payment.invoiceId}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (payment.note != null && payment.note!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          payment.note!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
