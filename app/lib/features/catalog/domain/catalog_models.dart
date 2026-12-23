class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.position,
  });

  final String id;
  final String name;
  final int position;
}

class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.priceMinor,
    required this.available,
    this.variants = const [],
  });

  final String id;
  final String categoryId;
  final String name;
  final String description;

  /// Precio en céntimos enteros (PEN). Ej: 1850 = S/ 18.50.
  final int priceMinor;
  final bool available;
  final List<String> variants;

  CatalogProduct copyWith({
    String? name,
    String? description,
    int? priceMinor,
    bool? available,
    List<String>? variants,
  }) {
    return CatalogProduct(
      id: id,
      categoryId: categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      priceMinor: priceMinor ?? this.priceMinor,
      available: available ?? this.available,
      variants: variants ?? this.variants,
    );
  }
}

abstract interface class CatalogRepository {
  List<ProductCategory> loadCategories();
  List<CatalogProduct> loadProducts();
}
