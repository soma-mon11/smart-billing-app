/// Product or billable service domain model.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.unitPrice,
    required this.unit,
  });

  final String id;
  final String name;
  final String description;
  final double unitPrice;
  final String unit;

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? unitPrice,
    String? unit,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      unitPrice: unitPrice ?? this.unitPrice,
      unit: unit ?? this.unit,
    );
  }
}
