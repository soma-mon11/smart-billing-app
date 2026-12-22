import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/business/presentation/business_profile_screen.dart';
import '../../features/customers/presentation/customer_details_screen.dart';
import '../../features/customers/presentation/customer_form_screen.dart';
import '../../features/customers/presentation/customers_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/invoices/presentation/create_invoice_screen.dart';
import '../../features/invoices/presentation/invoice_details_screen.dart';
import '../../features/invoices/presentation/invoice_pdf_preview_screen.dart';
import '../../features/invoices/presentation/invoices_screen.dart';
import '../../features/payments/presentation/payments_screen.dart';
import '../../features/products/presentation/product_details_screen.dart';
import '../../features/products/presentation/product_form_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../widgets/app_navigation_shell.dart';
import 'app_routes.dart';

/// Provides the application's [GoRouter] instance via Riverpod.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppNavigationShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                name: 'dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.customers,
                name: 'customers',
                builder: (context, state) => const CustomersScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'customerNew',
                    builder: (context, state) => const CustomerFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'customerDetail',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return CustomerDetailsScreen(customerId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'customerEdit',
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return CustomerFormScreen(customerId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.products,
                name: 'products',
                builder: (context, state) => const ProductsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'productNew',
                    builder: (context, state) => const ProductFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'productDetail',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return ProductDetailsScreen(productId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'productEdit',
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return ProductFormScreen(productId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.invoices,
                name: 'invoices',
                builder: (context, state) => const InvoicesScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'invoiceNew',
                    builder: (context, state) => const CreateInvoiceScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'invoiceDetail',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return InvoiceDetailsScreen(invoiceId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'pdf',
                        name: 'invoicePdf',
                        builder: (context, state) {
                          final id = state.pathParameters['id']!;
                          return InvoicePdfPreviewScreen(invoiceId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.payments,
                name: 'payments',
                builder: (context, state) => const PaymentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'business-profile',
                    name: 'businessProfile',
                    builder: (context, state) => const BusinessProfileScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.auth,
        name: 'auth',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Text('No route defined for ${state.uri.path}'),
      ),
    ),
  );
});
