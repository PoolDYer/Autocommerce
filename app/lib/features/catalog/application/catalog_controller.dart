import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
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
    this.isLoading = false,
  });

  final List<ProductCategory> categories;
  final List<CatalogProduct> products;
  final PlanQuotaPolicy quotaPolicy;
  final String? selectedCategoryId;
  final bool isLoading;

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
    List<ProductCategory>? categories,
    List<CatalogProduct>? products,
    PlanQuotaPolicy? quotaPolicy,
    String? selectedCategoryId,
    bool clearCategory = false,
    bool? isLoading,
  }) {
    return CatalogState(
      categories: categories ?? this.categories,
      products: products ?? this.products,
      quotaPolicy: quotaPolicy ?? this.quotaPolicy,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      isLoading: isLoading ?? this.isLoading,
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
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);

    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }

    return CatalogState(
      categories: repo.loadCategories(),
      products: repo.loadProducts(),
      quotaPolicy: quotaPolicy,
    );
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    state = state.copyWith(isLoading: true);
    final result = await ref
        .read(catalogRepositoryProvider)
        .fetchCatalog(businessId);
    result.fold(
      onSuccess: (data) {
        state = state.copyWith(
          categories: data.categories,
          products: data.products,
          isLoading: false,
        );
      },
      onFailure: (_) {
        state = state.copyWith(isLoading: false);
      },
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
        if (ref.read(appConfigProvider).usesRemoteBackend &&
            businessId.isNotEmpty) {
          unawaited(
            ref
                .read(catalogRepositoryProvider)
                .updateProduct(businessId: businessId, product: toggled),
          );
        }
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
    String description = '',
    String? imageUrl,
  }) {
    final result = _addProductUseCase.execute(
      name: name,
      priceMinor: priceMinor,
      categoryId: categoryId,
      existingProducts: state.products,
      quotaPolicy: state.quotaPolicy,
    );

    return result.fold(
      onSuccess: (baseProduct) {
        final product = baseProduct.copyWith(
          description: description.trim().isEmpty
              ? baseProduct.description
              : description.trim(),
          imageUrl: imageUrl,
        );
        state = state.copyWith(products: [product, ...state.products]);
        final businessId =
            ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
        if (ref.read(appConfigProvider).usesRemoteBackend &&
            businessId.isNotEmpty) {
          unawaited(
            ref
                .read(catalogRepositoryProvider)
                .createProduct(
                  businessId: businessId,
                  categoryId: categoryId,
                  name: name,
                  description: description,
                  priceMinor: priceMinor,
                  imageUrl: imageUrl,
                )
                .then((_) => refresh()),
          );
        }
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

  Future<Result<CatalogProduct>> updateProduct({
    required CatalogProduct existing,
    required String name,
    required String description,
    required int priceMinor,
    required String categoryId,
    String? imageUrl,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre del producto.'),
      );
    }
    if (priceMinor < 0) {
      return const Failure(
        ValidationAppError('El precio no puede ser negativo.'),
      );
    }

    final updated = existing.copyWith(
      name: trimmed,
      description: description.trim(),
      priceMinor: priceMinor,
      categoryId: categoryId,
      imageUrl: imageUrl ?? existing.imageUrl,
    );

    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      final remote = await ref
          .read(catalogRepositoryProvider)
          .updateProduct(businessId: businessId, product: updated);
      if (remote.isFailure) return remote;
    }

    state = state.copyWith(
      products: [
        for (final p in state.products)
          if (p.id == existing.id) updated else p,
      ],
    );
    return Success(updated);
  }

  Future<Result<void>> deleteProduct(String productId) async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      final remote = await ref
          .read(catalogRepositoryProvider)
          .deleteProduct(businessId: businessId, productId: productId);
      if (remote.isFailure) return remote;
    }
    state = state.copyWith(
      products: state.products.where((p) => p.id != productId).toList(),
    );
    return const Success(null);
  }

  Future<Result<ProductCategory>> createCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre de la categoría.'),
      );
    }
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    final res = await ref
        .read(catalogRepositoryProvider)
        .createCategory(
          businessId: businessId,
          name: trimmed,
          position: state.categories.length + 1,
        );
    res.fold(
      onSuccess: (cat) {
        state = state.copyWith(categories: [...state.categories, cat]);
      },
      onFailure: (_) {},
    );
    return res;
  }

  Future<Result<void>> deleteCategory(String categoryId) async {
    final hasProducts = state.products.any((p) => p.categoryId == categoryId);
    if (hasProducts) {
      return const Failure(
        ValidationAppError(
          'Reasigna o elimina los productos de esta categoría antes de borrarla.',
        ),
      );
    }
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    final res = await ref
        .read(catalogRepositoryProvider)
        .deleteCategory(businessId: businessId, categoryId: categoryId);
    res.fold(
      onSuccess: (_) {
        state = state.copyWith(
          categories: state.categories
              .where((c) => c.id != categoryId)
              .toList(),
          clearCategory: state.selectedCategoryId == categoryId,
        );
      },
      onFailure: (_) {},
    );
    return res;
  }

  Future<Result<String>> uploadProductImage({
    required String fileName,
    required List<int> bytes,
    required String contentType,
  }) async {
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    return ref
        .read(catalogRepositoryProvider)
        .uploadProductImage(
          businessId: businessId,
          fileName: fileName,
          bytes: bytes,
          contentType: contentType,
        );
  }
}

final catalogProvider = NotifierProvider<CatalogController, CatalogState>(
  CatalogController.new,
);
