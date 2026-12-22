import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/payment_method.dart';

/// Result returned from [showRecordPaymentDialog].
class RecordPaymentInput {
  const RecordPaymentInput({
    required this.amountCents,
    required this.method,
    required this.paidAt,
    this.note,
  });

  final int amountCents;
  final String method;
  final DateTime paidAt;
  final String? note;
}

/// Shows a dialog to record a full or partial payment against an invoice.
Future<RecordPaymentInput?> showRecordPaymentDialog({
  required BuildContext context,
  required int balanceDueCents,
  required String currencySymbol,
  String? invoiceNumber,
}) {
  return showDialog<RecordPaymentInput>(
    context: context,
    builder: (context) => _RecordPaymentDialog(
      balanceDueCents: balanceDueCents,
      currencySymbol: currencySymbol,
      invoiceNumber: invoiceNumber,
    ),
  );
}

class _RecordPaymentDialog extends StatefulWidget {
  const _RecordPaymentDialog({
    required this.balanceDueCents,
    required this.currencySymbol,
    this.invoiceNumber,
  });

  final int balanceDueCents;
  final String currencySymbol;
  final String? invoiceNumber;

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _noteController = TextEditingController();
  late DateTime _selectedDate;
  String _selectedMethod = PaymentMethod.cash.label;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _amountController = TextEditingController(
      text: (widget.balanceDueCents / 100).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  void _setAmountCents(int cents) {
    _amountController.text = (cents / 100).toStringAsFixed(2);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cents = AppFormatters.parseToCents(_amountController.text)!;
    Navigator.of(context).pop(
      RecordPaymentInput(
        amountCents: cents,
        method: _selectedMethod,
        paidAt: _selectedDate,
        note: _noteController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final halfCents = widget.balanceDueCents ~/ 2;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(
        widget.invoiceNumber != null
            ? 'Record Payment · ${widget.invoiceNumber}'
            : 'Record Payment',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingSm),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Outstanding Balance',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingSm),
                    Text(
                      AppFormatters.currencyFromCents(
                        widget.balanceDueCents,
                        symbol: widget.currencySymbol,
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              AppTextField(
                label: 'Payment Amount (${widget.currencySymbol})',
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Payment amount is required';
                  }
                  final cents = AppFormatters.parseToCents(value);
                  if (cents == null || cents <= 0) {
                    return 'Enter an amount greater than 0';
                  }
                  if (cents > widget.balanceDueCents) {
                    return 'Cannot exceed balance due';
                  }
                  return null;
                },
              ),
              if (widget.balanceDueCents >= 2) ...[
                const SizedBox(height: AppConstants.spacingXs),
                Wrap(
                  spacing: AppConstants.spacingXs,
                  children: [
                    ActionChip(
                      label: const Text('Full Balance'),
                      onPressed: () => _setAmountCents(widget.balanceDueCents),
                    ),
                    ActionChip(
                      label: const Text('50% Partial'),
                      onPressed: () => _setAmountCents(halfCents),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppConstants.spacingMd),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Payment Date',
                    suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                  ),
                  child: Text(AppFormatters.shortDate(_selectedDate)),
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              AppDropdownField<String>(
                label: 'Payment Method',
                value: _selectedMethod,
                items: PaymentMethod.values
                    .map(
                      (m) => DropdownMenuItem<String>(
                        value: m.label,
                        child: Text(m.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedMethod = value);
                  }
                },
              ),
              const SizedBox(height: AppConstants.spacingMd),
              AppTextField(
                label: 'Notes (Optional)',
                hintText: 'Reference, transaction ID, or notes',
                controller: _noteController,
              ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save Payment'),
        ),
      ],
    );
  }
}
