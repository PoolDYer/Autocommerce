import 'package:inbly/app/di/app_module_providers.dart';
import 'package:inbly/core/domain/domain_event.dart';
import 'package:inbly/core/domain/plan_quota_policy.dart';
import 'package:inbly/core/domain/result.dart';
import 'package:inbly/core/errors/app_error.dart';
import 'package:inbly/features/billing/domain/billing_models.dart';
import 'package:inbly/features/catalog/application/catalog_controller.dart';
import 'package:inbly/features/orders/application/orders_controller.dart';
import 'package:inbly/features/orders/domain/order_events.dart';
import 'package:inbly/features/orders/domain/order_models.dart';
import 'package:inbly/features/payments/domain/payment_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final class _ProPlanBillingGatewayStub implements BillingGateway {
  const _ProPlanBillingGatewayStub();

  @override
  BillingSnapshot loadCurrentSnapshot() => const BillingSnapshot(
    activeTier: PlanTier.proMonthly,
    usedMonthlyAutoReplies: 40,
    usedMonthlyOrders: 20,
    resetDateLabel: '1 de cada mes',
    isSimulated: true,
  );

  @override
  List<PlanQuotaPolicy> listAvailablePlans() => [
    PlanQuotaPolicy.forTier(PlanTier.proMonthly),
  ];

  @override
  Future<Result<BillingSnapshot>> fetchCurrentSnapshot(
    String businessId,
  ) async => Success(loadCurrentSnapshot());

  @override
  Future<Result<BillingSnapshot>> purchasePlan({
    required String businessId,
    required PlanTier tier,
  }) async => Success(loadCurrentSnapshot());

  @override
  Future<Result<BillingSnapshot>> restorePurchases(String businessId) async =>
      Success(loadCurrentSnapshot());
}

void main() {
  group('OrderState machine & OrdersController', () {
    test('calculates integer totals from price snapshots via Money VO', () {
      const order = OrderRecord(
        id: 'test-1',
        code: 'PED-001',
        customerName: 'Cliente DEMO',
        fulfillmentType: 'Recojo',
        state: OrderState.draft,
        items: [
          OrderItem(
            productId: 'p1',
            nameSnapshot: 'Hamburguesa Clásica',
            unitPriceMinor: 1800,
            quantity: 2,
          ),
          OrderItem(
            productId: 'p2',
            nameSnapshot: 'Chicha Morada',
            unitPriceMinor: 1200,
            quantity: 1,
          ),
        ],
        payment: PaymentSummary(
          providerLabel: 'Fake',
          reference: 'REF-1',
          amountMinor: 4800,
          state: PaymentState.pending,
        ),
        updatedAtLabel: 'Ahora',
      );

      expect(order.totalMinor, 4800);
      expect(order.totalMoney.format(), 'S/ 48.00');
    });

    test(
      'rejects invalid state transitions and publishes domain event on valid one',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final published = <DomainEvent>[];
        final sub = container
            .read(domainEventBusProvider)
            .stream
            .listen(published.add);
        addTearDown(sub.cancel);

        final controller = container.read(ordersProvider.notifier);

        // ord-01 inicia en awaitingPayment: no puede saltar directamente a fulfilled.
        final invalid = controller.transitionOrder(
          'ord-01',
          OrderState.fulfilled,
        );
        expect(invalid.isFailure, isTrue);
        expect(invalid.errorOrNull, isA<InvalidStateTransitionError>());

        // Sí puede pasar a paid.
        final valid = controller.transitionOrder('ord-01', OrderState.paid);
        expect(valid.isSuccess, isTrue);

        await Future<void>.delayed(Duration.zero);
        expect(published.whereType<OrderTransitionedEvent>().length, 1);

        final updated = container
            .read(ordersProvider)
            .firstWhere((o) => o.id == 'ord-01');
        expect(updated.state, OrderState.paid);
      },
    );

    test('manual reconciliation stays distinct from provider verification', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final outcome = container
          .read(ordersProvider.notifier)
          .reconcileManually('ord-02', 'Confirmado en caja DEMO');

      expect(outcome.isSuccess, isTrue);

      final updated = container
          .read(ordersProvider)
          .firstWhere((o) => o.id == 'ord-02');
      expect(updated.payment.state, PaymentState.reconciledManually);
      expect(updated.payment.state, isNot(PaymentState.verified));
      expect(updated.payment.reconciliationNote, 'Confirmado en caja DEMO');
    });

    test(
      'rejects manual reconciliation with empty reason or already verified payment',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final controller = container.read(ordersProvider.notifier);

        final emptyReason = controller.reconcileManually('ord-02', '   ');
        expect(emptyReason.isFailure, isTrue);
        expect(emptyReason.errorOrNull, isA<ValidationAppError>());

        // ord-03 ya está en PaymentState.verified: no puede sobreescribirse manualmente.
        final alreadyVerified = controller.reconcileManually(
          'ord-03',
          'Intento inválido',
        );
        expect(alreadyVerified.isFailure, isTrue);
        expect(alreadyVerified.errorOrNull, isA<InvalidStateTransitionError>());

        final verifiedOrder = container
            .read(ordersProvider)
            .firstWhere((o) => o.id == 'ord-03');
        expect(verifiedOrder.payment.state, PaymentState.verified);
      },
    );
  });

  group('CatalogController limits, validation & OCP port swapping', () {
    test('enforces Free plan 20 active products limit and validates inputs', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(catalogProvider.notifier);

      expect(
        controller
            .addDemoProduct(
              name: '   ',
              priceMinor: 1000,
              categoryId: 'cat-burgers',
            )
            .errorOrNull,
        isA<ValidationAppError>(),
      );
      expect(
        controller
            .addDemoProduct(
              name: 'Producto negativo',
              priceMinor: -100,
              categoryId: 'cat-burgers',
            )
            .errorOrNull,
        isA<ValidationAppError>(),
      );

      while (container.read(catalogProvider).activeProductCount < 20) {
        expect(
          controller
              .addDemoProduct(
                name: 'Producto extra',
                priceMinor: 1500,
                categoryId: 'cat-burgers',
              )
              .isSuccess,
          isTrue,
        );
      }

      // El producto activo #21 debe ser bloqueado por cuota Free.
      expect(
        controller
            .addDemoProduct(
              name: 'Excede cuota Free',
              priceMinor: 1500,
              categoryId: 'cat-burgers',
            )
            .errorOrNull,
        isA<PlanLimitAppError>(),
      );

      // Reactivar un producto agotado (prod-04) cuando ya hay 20 activos también se bloquea.
      expect(
        controller.toggleAvailability('prod-04').errorOrNull,
        isA<PlanLimitAppError>(),
      );
    });

    test(
      'swapping BillingGateway port to Pro lifts catalog quota without code changes (OCP/DIP)',
      () {
        final container = ProviderContainer(
          overrides: [
            billingGatewayProvider.overrideWithValue(
              const _ProPlanBillingGatewayStub(),
            ),
          ],
        );
        addTearDown(container.dispose);

        expect(container.read(catalogProvider).maxActiveProducts, 200);
      },
    );
  });
}
