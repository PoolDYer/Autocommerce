import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/catalog_models.dart';

class FakeCatalogRepository implements CatalogRepository {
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

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return const FakeCatalogRepository();
});

class CatalogState {
  const CatalogState({
    required this.categories,
    required this.products,
    this.selectedCategoryId,
  });

  final List<ProductCategory> categories;
  final List<CatalogProduct> products;
  final String? selectedCategoryId;

  List<CatalogProduct> get filteredProducts {
    if (selectedCategoryId == null) {
      return products;
    }
    return products.where((p) => p.categoryId == selectedCategoryId).toList();
  }

  int get activeProductCount => products.where((p) => p.available).length;

  CatalogState copyWith({
    List<CatalogProduct>? products,
    String? selectedCategoryId,
    bool clearCategory = false,
  }) {
    return CatalogState(
      categories: categories,
      products: products ?? this.products,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
    );
  }
}

class CatalogController extends Notifier<CatalogState> {
  static const int freePlanMaxActiveProducts = 20;

  @override
  CatalogState build() {
    final repo = ref.read(catalogRepositoryProvider);
    return CatalogState(
      categories: repo.loadCategories(),
      products: repo.loadProducts(),
    );
  }

  void selectCategory(String? categoryId) {
    state = state.copyWith(
      selectedCategoryId: categoryId,
      clearCategory: categoryId == null,
    );
  }

  bool toggleAvailability(String productId) {
    final match = state.products.where((p) => p.id == productId);
    if (match.isEmpty) {
      return false;
    }
    final target = match.first;
    if (!target.available &&
        state.activeProductCount >= freePlanMaxActiveProducts) {
      return false;
    }

    final updated = [
      for (final item in state.products)
        if (item.id == productId)
          item.copyWith(available: !item.available)
        else
          item,
    ];
    state = state.copyWith(products: updated);
    return true;
  }

  bool addDemoProduct({
    required String name,
    required int priceMinor,
    required String categoryId,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || priceMinor < 0) {
      return false;
    }
    if (state.activeProductCount >= freePlanMaxActiveProducts) {
      return false;
    }

    final nextId = 'prod-demo-${state.products.length + 1}';
    final product = CatalogProduct(
      id: nextId,
      categoryId: categoryId,
      name: trimmed,
      description: 'Producto agregado en modo DEMO.',
      priceMinor: priceMinor,
      available: true,
    );
    state = state.copyWith(products: [product, ...state.products]);
    return true;
  }
}

final catalogProvider = NotifierProvider<CatalogController, CatalogState>(
  CatalogController.new,
);
