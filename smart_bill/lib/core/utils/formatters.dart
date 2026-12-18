/// Lightweight formatting and safe minor-unit money helpers.
abstract final class AppFormatters {
  static String currency(num amount, {String symbol = '\$'}) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }

  /// Formats integer minor currency units (e.g. cents) without float drift.
  static String currencyFromCents(int cents, {String symbol = '\$'}) {
    final isNegative = cents < 0;
    final absCents = cents.abs();
    final major = absCents ~/ 100;
    final minor = (absCents % 100).toString().padLeft(2, '0');
    return '${isNegative ? '-' : ''}$symbol$major.$minor';
  }

  /// Safely parses a decimal string (e.g. "85.50") into integer minor units.
  /// Returns null if the input is not a valid decimal number.
  static int? parseToCents(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^(-?)(\d+)(?:\.(\d{0,2}))?$').firstMatch(trimmed);
    if (match == null) return null;

    final sign = match.group(1) == '-' ? -1 : 1;
    final major = int.parse(match.group(2)!);
    final minorRaw = match.group(3) ?? '';
    final minor = int.parse(minorRaw.padRight(2, '0'));
    return sign * (major * 100 + minor);
  }

  /// Converts a double price (e.g. from Product) safely to integer minor units.
  static int doubleToCents(double amount) => (amount * 100).round();

  static String shortDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
