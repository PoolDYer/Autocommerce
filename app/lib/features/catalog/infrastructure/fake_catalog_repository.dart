import '../domain/catalog_models.dart';

/// Adaptador Fake en memoria para Fase 1 y pruebas automatizadas.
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
}
