import 'package:flutter/material.dart';

import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_scaffold.dart';

/// Placeholder screen for Invoices management.
class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(
      title: 'Invoices',
      body: AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No invoices yet',
        subtitle: 'Create and manage customer invoices here.',
      ),
    );
  }
}
