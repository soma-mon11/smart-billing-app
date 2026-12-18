import 'dart:typed_data';

/// Supported currency option for SmartBill.
class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
  });

  final String code;
  final String symbol;
  final String name;

  String get displayLabel => '$code ($symbol) - $name';

  static const List<CurrencyOption> supported = [
    CurrencyOption(code: 'USD', symbol: '\$', name: 'US Dollar'),
    CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro'),
    CurrencyOption(code: 'GBP', symbol: '£', name: 'British Pound'),
    CurrencyOption(code: 'INR', symbol: '₹', name: 'Indian Rupee'),
    CurrencyOption(code: 'CAD', symbol: 'C\$', name: 'Canadian Dollar'),
    CurrencyOption(code: 'AUD', symbol: 'A\$', name: 'Australian Dollar'),
  ];

  static CurrencyOption byCode(String code) {
    return supported.firstWhere(
      (c) => c.code == code,
      orElse: () => supported.first,
    );
  }
}

/// Business profile & billing configuration used in settings and PDF invoices.
class BusinessProfile {
  const BusinessProfile({
    required this.businessName,
    required this.address,
    required this.phone,
    required this.email,
    required this.currencyCode,
    required this.taxEnabled,
    required this.taxLabel,
    required this.taxRate,
    this.logoBytes,
    this.logoFileName,
  });

  factory BusinessProfile.defaults() {
    return const BusinessProfile(
      businessName: 'SmartBill Studio',
      address: '123 Market Street, Suite 400',
      phone: '+1 555 014 8920',
      email: 'billing@smartbill.app',
      currencyCode: 'USD',
      taxEnabled: true,
      taxLabel: 'Tax',
      taxRate: 10.0,
    );
  }

  final String businessName;
  final String address;
  final String phone;
  final String email;
  final String currencyCode;
  final bool taxEnabled;
  final String taxLabel;
  final double taxRate;
  final Uint8List? logoBytes;
  final String? logoFileName;

  CurrencyOption get currency => CurrencyOption.byCode(currencyCode);

  BusinessProfile copyWith({
    String? businessName,
    String? address,
    String? phone,
    String? email,
    String? currencyCode,
    bool? taxEnabled,
    String? taxLabel,
    double? taxRate,
    Uint8List? logoBytes,
    String? logoFileName,
    bool clearLogo = false,
  }) {
    return BusinessProfile(
      businessName: businessName ?? this.businessName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      currencyCode: currencyCode ?? this.currencyCode,
      taxEnabled: taxEnabled ?? this.taxEnabled,
      taxLabel: taxLabel ?? this.taxLabel,
      taxRate: taxRate ?? this.taxRate,
      logoBytes: clearLogo ? null : (logoBytes ?? this.logoBytes),
      logoFileName: clearLogo ? null : (logoFileName ?? this.logoFileName),
    );
  }
}
