import 'package:autocommerce/features/catalog/data/fake_catalog_repository.dart';
import 'package:autocommerce/features/orders/data/fake_order_repository.dart';
import 'package:autocommerce/features/orders/domain/order_models.dart';
import 'package:autocommerce/features/payments/domain/payment_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderState machine & OrdersController', () {
    test('calculates integer totals from price snapshots', () {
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
    });

    test('rejects invalid state transitions and allows valid ones', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(ordersProvider.notifier);

      // ord-01 inicia en awaitingPayment: no puede saltar directamente a fulfilled.
      expect(
        controller.transitionOrder('ord-01', OrderState.fulfilled),
        isFalse,
      );
      // Sí puede pasar a paid.
      expect(controller.transitionOrder('ord-01', OrderState.paid), isTrue);

      final updated = container
          .read(ordersProvider)
          .firstWhere((o) => o.id == 'ord-01');
      expect(updated.state, OrderState.paid);
    });

    test('manual reconciliation stays distinct from provider verification', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ok = container
          .read(ordersProvider.notifier)
          .reconcileManually('ord-02', 'Confirmado en caja DEMO');

      expect(ok, isTrue);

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

        // Motivo vacío rechazado.
        expect(controller.reconcileManually('ord-02', '   '), isFalse);

        // ord-03 ya está en PaymentState.verified: no puede sobreescribirse manualmente.
        expect(
          controller.reconcileManually('ord-03', 'Intento inválido'),
          isFalse,
        );

        final verifiedOrder = container
            .read(ordersProvider)
            .firstWhere((o) => o.id == 'ord-03');
        expect(verifiedOrder.payment.state, PaymentState.verified);
      },
    );
  });

  group('CatalogController limits & validation', () {
    test('enforces Free plan 20 active products limit and validates inputs', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(catalogProvider.notifier);

      // Entradas inválidas rechazadas.
      expect(
        controller.addDemoProduct(
          name: '   ',
          priceMinor: 1000,
          categoryId: 'cat-burgers',
        ),
        isFalse,
      );
      expect(
        controller.addDemoProduct(
          name: 'Producto negativo',
          priceMinor: -100,
          categoryId: 'cat-burgers',
        ),
        isFalse,
      );

      // Llenar hasta 20 activos (inicia con 4 activos).
      while (container.read(catalogProvider).activeProductCount <
          CatalogController.freePlanMaxActiveProducts) {
        expect(
          controller.addDemoProduct(
            name: 'Producto extra',
            priceMinor: 1500,
            categoryId: 'cat-burgers',
          ),
          isTrue,
        );
      }

      // El producto activo #21 debe ser bloqueado por cuota Free.
      expect(
        controller.addDemoProduct(
          name: 'Excede cuota Free',
          priceMinor: 1500,
          categoryId: 'cat-burgers',
        ),
        isFalse,
      );

      // Reactivar un producto agotado (prod-04) cuando ya hay 20 activos también se bloquea.
      expect(controller.toggleAvailability('prod-04'), isFalse);
    });
  });
}
