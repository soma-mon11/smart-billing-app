/// Supported payment methods for recording invoice payments.
enum PaymentMethod {
  cash('Cash'),
  bankTransfer('Bank transfer'),
  upi('UPI'),
  other('Other');

  const PaymentMethod(this.label);

  final String label;

  /// Resolves a [PaymentMethod] from its display label, defaulting to [other].
  static PaymentMethod fromLabel(String value) {
    final normalized = value.trim().toLowerCase();
    for (final method in PaymentMethod.values) {
      if (method.label.toLowerCase() == normalized) {
        return method;
      }
    }
    return PaymentMethod.other;
  }
}
