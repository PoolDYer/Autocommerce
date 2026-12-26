import '../../../core/domain/result.dart';
import '../domain/catalog_models.dart';

/// Adaptador Fake en memoria para entorno local DEMO y pruebas automatizadas.
final class FakeCatalogRepository implements CatalogRepository {
  const FakeCatalogRepository();

  @override
  List<ProductCategory> loadCategories() => const [
    ProductCategory(id: 'cat-burgers', name: 'Hamburguesas', position: 1),
    ProductCategory(id: 'cat-dishes', name: 'Platos de fondo', position: 2),
    ProductCategory(id: 'cat-drinks', name: 'Bebidas', position: 3),
  ];

  @override
  List<CatalogProduct> loadProducts() => const [
    CatalogProduct(
      id: 'prod-01',
      categoryId: 'cat-burgers',
      name: 'Hamburguesa Clásica Huamanga',
      description:
          'Carne artesanal 150g, queso andino, lechuga fresca y papas fritas.',
      priceMinor: 1800,
      available: true,
      variants: ['Clásica', 'Con huevo (+S/ 2.00)'],
    ),
    CatalogProduct(
      id: 'prod-02',
      categoryId: 'cat-burgers',
      name: 'Hamburguesa Royal Doble',
      description: 'Doble carne, queso cheddar, tocino ahumado y salsa casa.',
      priceMinor: 2450,
      available: true,
      variants: ['Regular', 'Combo bebida'],
    ),
    CatalogProduct(
      id: 'prod-03',
      categoryId: 'cat-dishes',
      name: 'Lomo Saltado al Wok',
      description: 'Trozos de res salteados, arroz con choclo y papas nativas.',
      priceMinor: 2800,
      available: true,
    ),
    CatalogProduct(
      id: 'prod-04',
      categoryId: 'cat-dishes',
      name: 'Puca Picante Tradicional',
      description: 'Especialidad local servida con chicharrón y arroz blanco.',
      priceMinor: 2500,
      available: false,
    ),
    CatalogProduct(
      id: 'prod-05',
      categoryId: 'cat-drinks',
      name: 'Chicha Morada 1 Litro',
      description: 'Preparada al día con maíz morado, piña y canela.',
      priceMinor: 1200,
      available: true,
    ),
  ];

  @override
  Future<
    Result<({List<ProductCategory> categories, List<CatalogProduct> products})>
  >
  fetchCatalog(String businessId) async {
    return Success((categories: loadCategories(), products: loadProducts()));
  }

  @override
  Future<Result<ProductCategory>> createCategory({
    required String businessId,
    required String name,
    required int position,
  }) async {
    return Success(
      ProductCategory(
        id: 'cat-demo-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        position: position,
      ),
    );
  }

  @override
  Future<Result<void>> deleteCategory({
    required String businessId,
    required String categoryId,
  }) async => const Success(null);

  @override
  Future<Result<CatalogProduct>> createProduct({
    required String businessId,
    required String categoryId,
    required String name,
    required String description,
    required int priceMinor,
    String? imageUrl,
  }) async {
    return Success(
      CatalogProduct(
        id: 'prod-demo-${DateTime.now().millisecondsSinceEpoch}',
        categoryId: categoryId,
        name: name.trim(),
        description: description.trim(),
        priceMinor: priceMinor,
        available: true,
        imageUrl: imageUrl,
      ),
    );
  }

  @override
  Future<Result<CatalogProduct>> updateProduct({
    required String businessId,
    required CatalogProduct product,
  }) async => Success(product);

  @override
  Future<Result<void>> deleteProduct({
    required String businessId,
    required String productId,
  }) async => const Success(null);

  @override
  Future<Result<String>> uploadProductImage({
    required String businessId,
    required String fileName,
    required List<int> bytes,
    required String contentType,
  }) async => Success('local://$fileName');
}
