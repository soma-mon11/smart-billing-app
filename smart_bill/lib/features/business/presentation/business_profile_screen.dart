import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../domain/business_profile.dart';
import 'business_profile_controller.dart';

/// Screen for editing business details, logo, currency, and tax configuration.
class BusinessProfileScreen extends ConsumerStatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  ConsumerState<BusinessProfileScreen> createState() =>
      _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends ConsumerState<BusinessProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _taxLabelController = TextEditingController();
  final _taxRateController = TextEditingController();

  String _currencyCode = 'USD';
  bool _taxEnabled = true;
  Uint8List? _logoBytes;
  String? _logoFileName;
  String? _pickerError;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _taxLabelController.dispose();
    _taxRateController.dispose();
    super.dispose();
  }

  void _syncFromProfile(BusinessProfile profile) {
    _nameController.text = profile.businessName;
    _addressController.text = profile.address;
    _phoneController.text = profile.phone;
    _emailController.text = profile.email;
    _taxLabelController.text = profile.taxLabel;
    _taxRateController.text = profile.taxRate.toString();
    _currencyCode = profile.currencyCode;
    _taxEnabled = profile.taxEnabled;
    _logoBytes = profile.logoBytes;
    _logoFileName = profile.logoFileName;
    _initialized = true;
  }

  Future<void> _pickLogo() async {
    setState(() => _pickerError = null);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _logoBytes = bytes;
        _logoFileName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pickerError =
            'Image selection is not supported or was denied on this device.';
      });
    }
  }

  void _removeLogo() {
    setState(() {
      _logoBytes = null;
      _logoFileName = null;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedRate = double.tryParse(_taxRateController.text.trim()) ?? 0;
    final current = ref.read(businessProfileControllerProvider).profile;

    final updated = current.copyWith(
      businessName: _nameController.text.trim(),
      address: _addressController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      currencyCode: _currencyCode,
      taxEnabled: _taxEnabled,
      taxLabel: _taxLabelController.text.trim().isEmpty
          ? 'Tax'
          : _taxLabelController.text.trim(),
      taxRate: _taxEnabled ? parsedRate : 0,
      logoBytes: _logoBytes,
      logoFileName: _logoFileName,
      clearLogo: _logoBytes == null,
    );

    await ref
        .read(businessProfileControllerProvider.notifier)
        .saveProfile(updated);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(businessProfileControllerProvider);

    if (!_initialized && !state.isLoading) {
      _syncFromProfile(state.profile);
    }

    return AppScaffold(
      title: 'Business Profile',
      body: state.isLoading && !_initialized
          ? const LoadingIndicator(message: 'Loading business profile...')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.errorMessage != null) ...[
                      AppMessageBanner.error(
                        message: state.errorMessage!,
                        onDismiss: () => ref
                            .read(businessProfileControllerProvider.notifier)
                            .clearMessages(),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    if (_pickerError != null) ...[
                      AppMessageBanner.error(
                        message: _pickerError!,
                        onDismiss: () => setState(() => _pickerError = null),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    if (state.successMessage != null) ...[
                      AppMessageBanner.success(
                        message: state.successMessage!,
                        onDismiss: () => ref
                            .read(businessProfileControllerProvider.notifier)
                            .clearMessages(),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    _LogoCard(
                      logoBytes: _logoBytes,
                      logoFileName: _logoFileName,
                      isSaving: state.isSaving,
                      onPickLogo: _pickLogo,
                      onRemoveLogo: _removeLogo,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _DetailsCard(
                      nameController: _nameController,
                      addressController: _addressController,
                      phoneController: _phoneController,
                      emailController: _emailController,
                      enabled: !state.isSaving,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _BillingConfigCard(
                      currencyCode: _currencyCode,
                      taxEnabled: _taxEnabled,
                      taxLabelController: _taxLabelController,
                      taxRateController: _taxRateController,
                      enabled: !state.isSaving,
                      onCurrencyChanged: (value) {
                        if (value != null) {
                          setState(() => _currencyCode = value);
                        }
                      },
                      onTaxEnabledChanged: (value) {
                        setState(() => _taxEnabled = value);
                      },
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        label: 'Save Business Profile',
                        icon: Icons.save_outlined,
                        isLoading: state.isSaving,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _LogoCard extends StatelessWidget {
  const _LogoCard({
    required this.logoBytes,
    required this.logoFileName,
    required this.isSaving,
    required this.onPickLogo,
    required this.onRemoveLogo,
  });

  final Uint8List? logoBytes;
  final String? logoFileName;
  final bool isSaving;
  final VoidCallback onPickLogo;
  final VoidCallback onRemoveLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Business Logo (Optional)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingXs),
          Text(
            'Displayed at the top of generated PDF invoices.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Wrap(
            spacing: AppConstants.spacingMd,
            runSpacing: AppConstants.spacingMd,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: logoBytes != null
                    ? Image.memory(logoBytes!, fit: BoxFit.cover)
                    : const Icon(
                        Icons.storefront_outlined,
                        size: 32,
                        color: AppColors.textSecondary,
                      ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (logoFileName != null) ...[
                    Text(
                      logoFileName!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                  ],
                  Wrap(
                    spacing: AppConstants.spacingSm,
                    runSpacing: AppConstants.spacingSm,
                    children: [
                      AppButton(
                        label: logoBytes == null ? 'Upload Logo' : 'Change Logo',
                        icon: Icons.upload_outlined,
                        isOutlined: true,
                        onPressed: isSaving ? null : onPickLogo,
                      ),
                      if (logoBytes != null)
                        AppButton(
                          label: 'Remove',
                          icon: Icons.delete_outline,
                          isOutlined: true,
                          onPressed: isSaving ? null : onRemoveLogo,
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.nameController,
    required this.addressController,
    required this.phoneController,
    required this.emailController,
    required this.enabled,
  });

  final TextEditingController nameController;
  final TextEditingController addressController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Business Information',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          AppTextField(
            label: 'Business Name',
            hintText: 'SmartBill Studio',
            controller: nameController,
            enabled: enabled,
            prefixIcon: const Icon(Icons.business_outlined),
            validator: (v) =>
                AppValidators.requiredField(v, fieldName: 'Business name'),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          AppTextField(
            label: 'Business Address',
            hintText: '123 Market Street, Suite 400',
            controller: addressController,
            enabled: enabled,
            maxLines: 3,
            prefixIcon: const Icon(Icons.location_on_outlined),
            validator: (v) =>
                AppValidators.requiredField(v, fieldName: 'Business address'),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= AppConstants.mobileBreakpoint;
              final phoneField = AppTextField(
                label: 'Phone Number',
                hintText: '+1 555 014 8920',
                controller: phoneController,
                keyboardType: TextInputType.phone,
                enabled: enabled,
                prefixIcon: const Icon(Icons.phone_outlined),
                validator: AppValidators.phone,
              );
              final emailField = AppTextField(
                label: 'Business Email',
                hintText: 'billing@company.com',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                enabled: enabled,
                prefixIcon: const Icon(Icons.email_outlined),
                validator: AppValidators.email,
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: phoneField),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(child: emailField),
                  ],
                );
              }
              return Column(
                children: [
                  phoneField,
                  const SizedBox(height: AppConstants.spacingMd),
                  emailField,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BillingConfigCard extends StatelessWidget {
  const _BillingConfigCard({
    required this.currencyCode,
    required this.taxEnabled,
    required this.taxLabelController,
    required this.taxRateController,
    required this.enabled,
    required this.onCurrencyChanged,
    required this.onTaxEnabledChanged,
  });

  final String currencyCode;
  final bool taxEnabled;
  final TextEditingController taxLabelController;
  final TextEditingController taxRateController;
  final bool enabled;
  final void Function(String?) onCurrencyChanged;
  final ValueChanged<bool> onTaxEnabledChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Currency & Tax Configuration',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          AppDropdownField<String>(
            label: 'Default Currency',
            value: currencyCode,
            enabled: enabled,
            prefixIcon: const Icon(Icons.payments_outlined),
            items: CurrencyOption.supported
                .map(
                  (currency) => DropdownMenuItem<String>(
                    value: currency.code,
                    child: Text(currency.displayLabel),
                  ),
                )
                .toList(),
            onChanged: onCurrencyChanged,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable Default Tax'),
            subtitle: const Text('Apply a default tax rate to new invoices'),
            value: taxEnabled,
            onChanged: enabled ? onTaxEnabledChanged : null,
          ),
          if (taxEnabled) ...[
            const SizedBox(height: AppConstants.spacingSm),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= AppConstants.mobileBreakpoint;
                final labelField = AppTextField(
                  label: 'Tax Label',
                  hintText: 'GST / VAT / Sales Tax',
                  controller: taxLabelController,
                  enabled: enabled,
                  prefixIcon: const Icon(Icons.label_outline),
                  validator: (v) =>
                      AppValidators.requiredField(v, fieldName: 'Tax label'),
                );
                final rateField = AppTextField(
                  label: 'Default Tax Rate (%)',
                  hintText: '10.0',
                  controller: taxRateController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  enabled: enabled,
                  prefixIcon: const Icon(Icons.percent_outlined),
                  validator: (v) =>
                      AppValidators.percentage(v, fieldName: 'Tax rate'),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: labelField),
                      const SizedBox(width: AppConstants.spacingMd),
                      Expanded(child: rateField),
                    ],
                  );
                }
                return Column(
                  children: [
                    labelField,
                    const SizedBox(height: AppConstants.spacingMd),
                    rateField,
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
