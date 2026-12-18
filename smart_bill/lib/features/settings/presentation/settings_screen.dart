import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../business/domain/business_profile.dart';
import '../../business/presentation/business_profile_controller.dart';

/// Application settings screen covering business profile, currency, tax,
/// account information, and logout.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final success = await ref.read(authControllerProvider.notifier).signOut();
    if (success && context.mounted) {
      context.go(AppRoutes.auth);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final businessState = ref.watch(businessProfileControllerProvider);
    final profile = businessState.profile;
    final user = authState.user;

    return AppScaffold(
      title: 'Settings',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusSm),
                          border: Border.all(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: profile.logoBytes != null
                            ? Image.memory(profile.logoBytes!, fit: BoxFit.cover)
                            : const Icon(
                                Icons.storefront_outlined,
                                color: AppColors.primary,
                              ),
                      ),
                      const SizedBox(width: AppConstants.spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.businessName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${profile.email} · ${profile.phone}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  Text(
                    profile.address,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  AppButton(
                    label: 'Edit Business Profile',
                    icon: Icons.edit_outlined,
                    isOutlined: true,
                    onPressed: () {
                      ref
                          .read(businessProfileControllerProvider.notifier)
                          .clearMessages();
                      context.go(AppRoutes.businessProfile);
                    },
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
                    'Currency & Tax',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingXs),
                  Text(
                    'Defaults applied to new invoices and PDF exports.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  AppDropdownField<String>(
                    label: 'Currency',
                    value: profile.currencyCode,
                    enabled: !businessState.isSaving,
                    prefixIcon: const Icon(Icons.payments_outlined),
                    items: CurrencyOption.supported
                        .map(
                          (currency) => DropdownMenuItem<String>(
                            value: currency.code,
                            child: Text(currency.displayLabel),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null && value != profile.currencyCode) {
                        ref
                            .read(businessProfileControllerProvider.notifier)
                            .updateCurrency(value);
                      }
                    },
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Default Tax'),
                    subtitle: Text(
                      profile.taxEnabled
                          ? '${profile.taxLabel} (${profile.taxRate.toStringAsFixed(1)}%)'
                          : 'Tax disabled',
                    ),
                    value: profile.taxEnabled,
                    onChanged: businessState.isSaving
                        ? null
                        : (enabled) {
                            ref
                                .read(
                                  businessProfileControllerProvider.notifier,
                                )
                                .updateTaxSettings(
                                  taxEnabled: enabled,
                                  taxLabel: profile.taxLabel,
                                  taxRate: profile.taxRate,
                                );
                          },
                  ),
                  const SizedBox(height: AppConstants.spacingXs),
                  AppButton(
                    label: 'Configure Tax Details',
                    icon: Icons.tune_outlined,
                    isOutlined: true,
                    onPressed: () {
                      ref
                          .read(businessProfileControllerProvider.notifier)
                          .clearMessages();
                      context.go(AppRoutes.businessProfile);
                    },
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
                    'Account',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingXs),
                  Text(
                    user != null
                        ? 'Signed in as ${user.displayName ?? user.email} (${user.email})'
                        : 'Not signed in. Connect Firebase Authentication to manage sessions.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  Wrap(
                    spacing: AppConstants.spacingSm,
                    runSpacing: AppConstants.spacingSm,
                    children: [
                      if (user == null)
                        AppButton(
                          label: 'Go to Sign In',
                          icon: Icons.login,
                          onPressed: () {
                            ref
                                .read(authControllerProvider.notifier)
                                .clearMessages();
                            context.go(AppRoutes.auth);
                          },
                        ),
                      AppButton(
                        label: 'Sign Out',
                        icon: Icons.logout,
                        isOutlined: true,
                        isLoading: authState.isLoading,
                        onPressed: () => _handleSignOut(context, ref),
                      ),
                    ],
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
