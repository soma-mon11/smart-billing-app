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
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../business/presentation/business_profile_controller.dart';
import '../domain/product.dart';
import 'products_controller.dart';
import 'widgets/delete_product_dialog.dart';

/// Products listing screen with search, responsive cards/table, and CRUD actions.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await showDeleteProductDialog(context, product);
    if (!confirmed || !mounted) return;
    await ref
        .read(productsControllerProvider.notifier)
        .deleteProduct(product.id);
  }

  void _openAddForm() {
    ref.read(productsControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.productNew);
  }

  void _openDetails(Product product) {
    ref.read(productsControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.productDetail(product.id));
  }

  void _openEditForm(Product product) {
    ref.read(productsControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.productEdit(product.id));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsControllerProvider);
    final currencySymbol = ref.watch(
      businessProfileControllerProvider.select((s) => s.profile.currency.symbol),
    );
    final filtered = state.filteredProducts;

    return AppScaffold(
      title: 'Products',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppConstants.spacingMd),
          child: AppButton(
            label: 'Add Product',
            icon: Icons.add,
            onPressed: _openAddForm,
          ),
        ),
      ],
      body: state.isLoading && state.products.isEmpty
          ? const LoadingIndicator(message: 'Loading products...')
          : state.errorMessage != null && state.products.isEmpty
              ? AppErrorWidget(
                  message: state.errorMessage!,
                  onRetry: () => ref
                      .read(productsControllerProvider.notifier)
                      .loadProducts(),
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
                                  .read(productsControllerProvider.notifier)
                                  .clearMessages(),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                          ],
                          if (state.errorMessage != null) ...[
                            AppMessageBanner.error(
                              message: state.errorMessage!,
                              onDismiss: () => ref
                                  .read(productsControllerProvider.notifier)
                                  .clearMessages(),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                          ],
                          TextField(
                            controller: _searchController,
                            onChanged: (value) => ref
                                .read(productsControllerProvider.notifier)
                                .setSearchQuery(value),
                            decoration: InputDecoration(
                              hintText:
                                  'Search by name, description, unit, or ID...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: state.searchQuery.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(Icons.close),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(
                                              productsControllerProvider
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
                          ? state.products.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.inventory_2_outlined,
                                  title: 'No products yet',
                                  subtitle:
                                      'Add products or services to include them in invoices.',
                                  action: AppButton(
                                    label: 'Add Product',
                                    icon: Icons.add,
                                    onPressed: _openAddForm,
                                  ),
                                )
                              : AppEmptyState(
                                  icon: Icons.search_off_outlined,
                                  title: 'No matching products',
                                  subtitle:
                                      'Try a different name, description, unit, or ID.',
                                  action: AppButton(
                                    label: 'Clear Search',
                                    isOutlined: true,
                                    onPressed: () {
                                      _searchController.clear();
                                      ref
                                          .read(
                                            productsControllerProvider.notifier,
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
                                  return _ProductsTable(
                                    products: filtered,
                                    currencySymbol: currencySymbol,
                                    onView: _openDetails,
                                    onEdit: _openEditForm,
                                    onDelete: _confirmDelete,
                                  );
                                }

                                return _ProductsCardList(
                                  products: filtered,
                                  currencySymbol: currencySymbol,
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

class _ProductsCardList extends StatelessWidget {
  const _ProductsCardList({
    required this.products,
    required this.currencySymbol,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Product> products;
  final String currencySymbol;
  final void Function(Product) onView;
  final void Function(Product) onEdit;
  final void Function(Product) onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      itemCount: products.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppConstants.spacingSm),
      itemBuilder: (context, index) {
        final product = products[index];
        return AppCard(
          onTap: () => onView(product),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    product.id,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (product.description.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spacingXs),
                Text(
                  product.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spacingSm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${AppFormatters.currency(product.unitPrice, symbol: currencySymbol)} / ${product.unit}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'View details',
                    icon: const Icon(Icons.visibility_outlined, size: 20),
                    onPressed: () => onView(product),
                  ),
                  IconButton(
                    tooltip: 'Edit product',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => onEdit(product),
                  ),
                  IconButton(
                    tooltip: 'Delete product',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.error,
                    ),
                    onPressed: () => onDelete(product),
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

class _ProductsTable extends StatelessWidget {
  const _ProductsTable({
    required this.products,
    required this.currencySymbol,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Product> products;
  final String currencySymbol;
  final void Function(Product) onView;
  final void Function(Product) onEdit;
  final void Function(Product) onDelete;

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
                    DataColumn(label: Text('Unit Price')),
                    DataColumn(label: Text('Unit')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: products.map((product) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            product.id,
                            style:
                                const TextStyle(color: AppColors.textSecondary),
                          ),
                          onTap: () => onView(product),
                        ),
                        DataCell(
                          Text(
                            product.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onTap: () => onView(product),
                        ),
                        DataCell(
                          Text(
                            AppFormatters.currency(
                              product.unitPrice,
                              symbol: currencySymbol,
                            ),
                          ),
                        ),
                        DataCell(Text(product.unit)),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'View details',
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                ),
                                onPressed: () => onView(product),
                              ),
                              IconButton(
                                tooltip: 'Edit product',
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                onPressed: () => onEdit(product),
                              ),
                              IconButton(
                                tooltip: 'Delete product',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                onPressed: () => onDelete(product),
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
