/// Domain exception for customer operations (e.g. duplicate records).
class CustomerException implements Exception {
  const CustomerException(this.message);

  final String message;

  @override
  String toString() => message;
}
