/// Named route paths for SmartBill.
abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String customers = '/customers';
  static const String products = '/products';
  static const String invoices = '/invoices';
  static const String settings = '/settings';

  // Authentication routes
  static const String auth = '/auth';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
}
