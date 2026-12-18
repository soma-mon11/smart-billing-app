/// Domain exception for invoice validation and persistence errors.
class InvoiceException implements Exception {
  const InvoiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
