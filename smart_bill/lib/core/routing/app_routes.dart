/// Named route paths for SmartBill.
abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String customers = '/customers';
  static const String customerNew = '/customers/new';
  static String customerDetail(String id) => '/customers/$id';
  static String customerEdit(String id) => '/customers/$id/edit';

  static const String products = '/products';
  static const String productNew = '/products/new';
  static String productDetail(String id) => '/products/$id';
  static String productEdit(String id) => '/products/$id/edit';
  static const String invoices = '/invoices';
  static const String invoiceNew = '/invoices/new';
  static String invoiceDetail(String id) => '/invoices/$id';
  static String invoicePdf(String id) => '/invoices/$id/pdf';
  static const String payments = '/payments';
  static const String settings = '/settings';
  static const String businessProfile = '/settings/business-profile';

  // Authentication routes
  static const String auth = '/auth';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
}
