import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/catalog_models.dart';

/// Caso de uso: agregar producto validando reglas de negocio y cuota del plan activo.
final class AddCatalogProductUseCase {
  const AddCatalogProductUseCase();

  Result<CatalogProduct> execute({
    required String name,
    required int priceMinor,
    required String categoryId,
    required List<CatalogProduct> existingProducts,
    required PlanQuotaPolicy quotaPolicy,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre del producto.'),
      );
    }
    if (priceMinor < 0) {
      return const Failure(
        ValidationAppError('El precio en céntimos no puede ser negativo.'),
      );
    }

    final activeCount = existingProducts.where((p) => p.available).length;
    if (!quotaPolicy.canActivateAnotherProduct(activeCount)) {
      return Failure(
        PlanLimitAppError(
          'Límite del plan ${quotaPolicy.tier.displayLabel} alcanzado '
          '(${quotaPolicy.maxActiveProducts} productos activos).',
        ),
      );
    }

    return Success(
      CatalogProduct(
        id: 'prod-demo-${existingProducts.length + 1}',
        categoryId: categoryId,
        name: trimmed,
        description: 'Producto agregado en modo DEMO.',
        priceMinor: priceMinor,
        available: true,
      ),
    );
  }
}

/// Caso de uso: alternar disponibilidad respetando la cuota máxima de activos.
final class ToggleProductAvailabilityUseCase {
  const ToggleProductAvailabilityUseCase();

  Result<List<CatalogProduct>> execute({
    required String productId,
    required List<CatalogProduct> existingProducts,
    required PlanQuotaPolicy quotaPolicy,
  }) {
    final match = existingProducts.where((p) => p.id == productId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Producto no encontrado.'));
    }

    final target = match.first;
    final activeCount = existingProducts.where((p) => p.available).length;
    if (!target.available &&
        !quotaPolicy.canActivateAnotherProduct(activeCount)) {
      return Failure(
        PlanLimitAppError(
          'Límite del plan ${quotaPolicy.tier.displayLabel} alcanzado '
          '(${quotaPolicy.maxActiveProducts} productos activos).',
        ),
      );
    }

    final updated = [
      for (final item in existingProducts)
        if (item.id == productId)
          item.copyWith(available: !item.available)
        else
          item,
    ];
    return Success(updated);
  }
}
