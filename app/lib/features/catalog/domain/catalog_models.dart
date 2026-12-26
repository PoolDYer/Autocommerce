import '../../../core/domain/result.dart';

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
    this.imageUrl,
  });

  final String id;
  final String categoryId;
  final String name;
  final String description;

  /// Precio en céntimos enteros (PEN). Ej: 1850 = S/ 18.50.
  final int priceMinor;
  final bool available;
  final List<String> variants;
  final String? imageUrl;

  CatalogProduct copyWith({
    String? categoryId,
    String? name,
    String? description,
    int? priceMinor,
    bool? available,
    List<String>? variants,
    String? imageUrl,
    bool clearImageUrl = false,
  }) {
    return CatalogProduct(
      id: id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      priceMinor: priceMinor ?? this.priceMinor,
      available: available ?? this.available,
      variants: variants ?? this.variants,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
    );
  }
}

abstract interface class CatalogRepository {
  List<ProductCategory> loadCategories();
  List<CatalogProduct> loadProducts();

  Future<
    Result<({List<ProductCategory> categories, List<CatalogProduct> products})>
  >
  fetchCatalog(String businessId);

  Future<Result<ProductCategory>> createCategory({
    required String businessId,
    required String name,
    required int position,
  });

  Future<Result<void>> deleteCategory({
    required String businessId,
    required String categoryId,
  });

  Future<Result<CatalogProduct>> createProduct({
    required String businessId,
    required String categoryId,
    required String name,
    required String description,
    required int priceMinor,
    String? imageUrl,
  });

  Future<Result<CatalogProduct>> updateProduct({
    required String businessId,
    required CatalogProduct product,
  });

  Future<Result<void>> deleteProduct({
    required String businessId,
    required String productId,
  });

  Future<Result<String>> uploadProductImage({
    required String businessId,
    required String fileName,
    required List<int> bytes,
    required String contentType,
  });
}
