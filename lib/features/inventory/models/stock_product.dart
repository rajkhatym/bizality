class StockProduct {
  final String id;
  final String name;
  final String barcode;
  final double price;
  final int stock;
  final int minStock;
  final String category;

  const StockProduct({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    required this.stock,
    this.minStock = 5,
    this.category = 'General',
  });

  bool get isLowStock => stock <= minStock;
  bool get isOutOfStock => stock <= 0;

  StockProduct copyWith({
    String? id,
    String? name,
    String? barcode,
    double? price,
    int? stock,
    int? minStock,
    String? category,
  }) {
    return StockProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      category: category ?? this.category,
    );
  }
}
