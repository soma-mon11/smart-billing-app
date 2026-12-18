/// Lightweight formatting helpers.
abstract final class AppFormatters {
  static String currency(num amount, {String symbol = '\$'}) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }
}
