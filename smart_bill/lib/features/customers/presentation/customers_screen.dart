import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_widget.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../domain/customer.dart';
import 'customers_controller.dart';
import 'widgets/delete_customer_dialog.dart';

/// Customers listing screen with search, responsive cards/table, and CRUD actions.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(Customer customer) async {
    final confirmed = await showDeleteCustomerDialog(context, customer);
    if (!confirmed || !mounted) return;
    await ref
        .read(customersControllerProvider.notifier)
        .deleteCustomer(customer.id);
  }

  void _openAddForm() {
    ref.read(customersControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.customerNew);
  }

  void _openDetails(Customer customer) {
    ref.read(customersControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.customerDetail(customer.id));
  }

  void _openEditForm(Customer customer) {
    ref.read(customersControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.customerEdit(customer.id));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customersControllerProvider);
    final filtered = state.filteredCustomers;

    return AppScaffold(
      title: 'Customers',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppConstants.spacingMd),
          child: AppButton(
            label: 'Add Customer',
            icon: Icons.add,
            onPressed: _openAddForm,
          ),
        ),
      ],
      body: state.isLoading && state.customers.isEmpty
          ? const LoadingIndicator(message: 'Loading customers...')
          : state.errorMessage != null && state.customers.isEmpty
              ? AppErrorWidget(
                  message: state.errorMessage!,
                  onRetry: () => ref
                      .read(customersControllerProvider.notifier)
                      .loadCustomers(),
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
                        children: [
                          if (state.successMessage != null) ...[
                            AppMessageBanner.success(
                              message: state.successMessage!,
                              onDismiss: () => ref
                                  .read(customersControllerProvider.notifier)
                                  .clearMessages(),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                          ],
                          if (state.errorMessage != null) ...[
                            AppMessageBanner.error(
                              message: state.errorMessage!,
                              onDismiss: () => ref
                                  .read(customersControllerProvider.notifier)
                                  .clearMessages(),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                          ],
                          TextField(
                            controller: _searchController,
                            onChanged: (value) => ref
                                .read(customersControllerProvider.notifier)
                                .setSearchQuery(value),
                            decoration: InputDecoration(
                              hintText:
                                  'Search by name, email, phone, or ID...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: state.searchQuery.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(Icons.close),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(
                                              customersControllerProvider
                                                  .notifier,
                                            )
                                            .setSearchQuery('');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? state.customers.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.people_outline,
                                  title: 'No customers yet',
                                  subtitle:
                                      'Add your first customer to start creating invoices.',
                                  action: AppButton(
                                    label: 'Add Customer',
                                    icon: Icons.add,
                                    onPressed: _openAddForm,
                                  ),
                                )
                              : AppEmptyState(
                                  icon: Icons.search_off_outlined,
                                  title: 'No matching customers',
                                  subtitle:
                                      'Try a different name, email, phone, or ID.',
                                  action: AppButton(
                                    label: 'Clear Search',
                                    isOutlined: true,
                                    onPressed: () {
                                      _searchController.clear();
                                      ref
                                          .read(
                                            customersControllerProvider
                                                .notifier,
                                          )
                                          .setSearchQuery('');
                                    },
                                  ),
                                )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final isDesktopOrTablet =
                                    constraints.maxWidth >=
                                        AppConstants.mobileBreakpoint;

                                if (isDesktopOrTablet) {
                                  return _CustomersTable(
                                    customers: filtered,
                                    onView: _openDetails,
                                    onEdit: _openEditForm,
                                    onDelete: _confirmDelete,
                                  );
                                }

                                return _CustomersCardList(
                                  customers: filtered,
                                  onView: _openDetails,
                                  onEdit: _openEditForm,
                                  onDelete: _confirmDelete,
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}

class _CustomersCardList extends StatelessWidget {
  const _CustomersCardList({
    required this.customers,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Customer> customers;
  final void Function(Customer) onView;
  final void Function(Customer) onEdit;
  final void Function(Customer) onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      itemCount: customers.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppConstants.spacingSm),
      itemBuilder: (context, index) {
        final customer = customers[index];
        return AppCard(
          onTap: () => onView(customer),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      customer.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    customer.id,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingXs),
              Text(
                customer.email,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                customer.phone,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'View details',
                    icon: const Icon(Icons.visibility_outlined, size: 20),
                    onPressed: () => onView(customer),
                  ),
                  IconButton(
                    tooltip: 'Edit customer',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => onEdit(customer),
                  ),
                  IconButton(
                    tooltip: 'Delete customer',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.error,
                    ),
                    onPressed: () => onDelete(customer),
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

class _CustomersTable extends StatelessWidget {
  const _CustomersTable({
    required this.customers,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Customer> customers;
  final void Function(Customer) onView;
  final void Function(Customer) onEdit;
  final void Function(Customer) onDelete;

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
                  columnSpacing: 24,
                  horizontalMargin: 16,
                  columns: const [
                    DataColumn(label: Text('ID')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Phone')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Actions')),
                  ],
            rows: customers.map((customer) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      customer.id,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    onTap: () => onView(customer),
                  ),
                  DataCell(
                    Text(
                      customer.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () => onView(customer),
                  ),
                  DataCell(Text(customer.phone)),
                  DataCell(Text(customer.email)),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View details',
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          onPressed: () => onView(customer),
                        ),
                        IconButton(
                          tooltip: 'Edit customer',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => onEdit(customer),
                        ),
                        IconButton(
                          tooltip: 'Delete customer',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: AppColors.error,
                          ),
                          onPressed: () => onDelete(customer),
                        ),
                      ],
                    ),
                  ),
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
