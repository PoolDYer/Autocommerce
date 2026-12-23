import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../auth/application/auth_controller.dart';
import '../../billing/application/billing_providers.dart';
import '../domain/catalog_events.dart';
import '../domain/catalog_models.dart';
import 'catalog_use_cases.dart';

class CatalogState {
  const CatalogState({
    required this.categories,
    required this.products,
    required this.quotaPolicy,
    this.selectedCategoryId,
  });

  final List<ProductCategory> categories;
  final List<CatalogProduct> products;
  final PlanQuotaPolicy quotaPolicy;
  final String? selectedCategoryId;

  List<CatalogProduct> get filteredProducts {
    if (selectedCategoryId == null) {
      return products;
    }
    return products.where((p) => p.categoryId == selectedCategoryId).toList();
  }

  int get activeProductCount => products.where((p) => p.available).length;

  int get maxActiveProducts => quotaPolicy.maxActiveProducts;

  bool get canAddActiveProduct =>
      quotaPolicy.canActivateAnotherProduct(activeProductCount);

  CatalogState copyWith({
    List<CatalogProduct>? products,
    PlanQuotaPolicy? quotaPolicy,
    String? selectedCategoryId,
    bool clearCategory = false,
  }) {
    return CatalogState(
      categories: categories,
      products: products ?? this.products,
      quotaPolicy: quotaPolicy ?? this.quotaPolicy,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
    );
  }
}

class CatalogController extends Notifier<CatalogState> {
  static const _addProductUseCase = AddCatalogProductUseCase();
  static const _toggleAvailabilityUseCase = ToggleProductAvailabilityUseCase();

  @override
  CatalogState build() {
    final repo = ref.read(catalogRepositoryProvider);
    final quotaPolicy = ref.watch(activePlanQuotaPolicyProvider);
    return CatalogState(
      categories: repo.loadCategories(),
      products: repo.loadProducts(),
      quotaPolicy: quotaPolicy,
    );
  }

  void selectCategory(String? categoryId) {
    state = state.copyWith(
      selectedCategoryId: categoryId,
      clearCategory: categoryId == null,
    );
  }

  Result<void> toggleAvailability(String productId) {
    final result = _toggleAvailabilityUseCase.execute(
      productId: productId,
      existingProducts: state.products,
      quotaPolicy: state.quotaPolicy,
    );

    return result.fold(
      onSuccess: (updatedProducts) {
        final toggled = updatedProducts.firstWhere((p) => p.id == productId);
        state = state.copyWith(products: updatedProducts);
        final businessId =
            ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
        ref
            .read(domainEventBusProvider)
            .publish(
              CatalogProductAvailabilityChangedEvent(
                occurredAtUtc: DateTime.now().toUtc(),
                businessId: businessId,
                productId: productId,
                available: toggled.available,
              ),
            );
        return const Success(null);
      },
      onFailure: Failure.new,
    );
  }

  Result<CatalogProduct> addDemoProduct({
    required String name,
    required int priceMinor,
    required String categoryId,
  }) {
    final result = _addProductUseCase.execute(
      name: name,
      priceMinor: priceMinor,
      categoryId: categoryId,
      existingProducts: state.products,
      quotaPolicy: state.quotaPolicy,
    );

    return result.fold(
      onSuccess: (product) {
        state = state.copyWith(products: [product, ...state.products]);
        final businessId =
            ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
        ref
            .read(domainEventBusProvider)
            .publish(
              CatalogProductAddedEvent(
                occurredAtUtc: DateTime.now().toUtc(),
                businessId: businessId,
                productId: product.id,
                priceMinor: product.priceMinor,
              ),
            );
        return Success(product);
      },
      onFailure: Failure.new,
    );
  }
}

final catalogProvider = NotifierProvider<CatalogController, CatalogState>(
  CatalogController.new,
);
