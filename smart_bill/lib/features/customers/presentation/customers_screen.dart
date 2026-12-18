import 'package:flutter/material.dart';

import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_scaffold.dart';

/// Placeholder screen for Customers management.
class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(
      title: 'Customers',
      body: AppEmptyState(
        icon: Icons.people_outline,
        title: 'No customers yet',
        subtitle: 'Customer profiles and billing contacts will appear here.',
      ),
    );
  }
}
