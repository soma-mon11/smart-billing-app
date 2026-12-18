import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Result returned from [showRecordPaymentDialog].
class RecordPaymentInput {
  const RecordPaymentInput({
    required this.amountCents,
    required this.method,
    this.note,
  });

  final int amountCents;
  final String method;
  final String? note;
}

/// Shows a dialog to record a full or partial payment against an invoice.
Future<RecordPaymentInput?> showRecordPaymentDialog({
  required BuildContext context,
  required int balanceDueCents,
  required String currencySymbol,
}) {
  return showDialog<RecordPaymentInput>(
    context: context,
    builder: (context) => _RecordPaymentDialog(
      balanceDueCents: balanceDueCents,
      currencySymbol: currencySymbol,
    ),
  );
}

class _RecordPaymentDialog extends StatefulWidget {
  const _RecordPaymentDialog({
    required this.balanceDueCents,
    required this.currencySymbol,
  });

  final int balanceDueCents;
  final String currencySymbol;

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _noteController = TextEditingController();
  String _selectedMethod = 'Bank Transfer';

  static const _methods = <String>[
    'Bank Transfer',
    'Cash',
    'Card',
    'Online / UPI',
  ];

  @override
  void initState() {
    super.initState();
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

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cents = AppFormatters.parseToCents(_amountController.text)!;
    Navigator.of(context).pop(
      RecordPaymentInput(
        amountCents: cents,
        method: _selectedMethod,
        note: _noteController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record Payment'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Balance due: ${AppFormatters.currencyFromCents(widget.balanceDueCents, symbol: widget.currencySymbol)}',
                style: Theme.of(context).textTheme.bodySmall,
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
              const SizedBox(height: AppConstants.spacingMd),
              AppDropdownField<String>(
                label: 'Payment Method',
                value: _selectedMethod,
                items: _methods
                    .map(
                      (m) => DropdownMenuItem<String>(
                        value: m,
                        child: Text(m),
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
                label: 'Note (Optional)',
                hintText: 'Reference or transaction ID',
                controller: _noteController,
              ),
            ],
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
