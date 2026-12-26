import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inbly/app/app.dart';
import 'package:inbly/core/config/app_config.dart';
import 'package:inbly/core/errors/observability.dart';
import 'package:inbly/features/automation/application/automation_controller.dart';
import 'package:inbly/features/catalog/application/catalog_controller.dart';
import 'package:inbly/features/orders/application/orders_controller.dart';
import 'package:inbly/features/settings/application/settings_providers.dart';

void main() {
  group('Observability PII sanitization', () {
    test('redacts emails, phones and bearer tokens', () {
      const raw =
          'Auth error Bearer eyJhbGciOiJIUzI1NiJ9.abc.def for user@example.com phone +51 987 654 321';
      final safe = Observability.sanitize(raw);
      expect(safe, isNot(contains('eyJhbGci')));
      expect(safe, isNot(contains('user@example.com')));
      expect(safe, isNot(contains('987 654 321')));
      expect(safe, contains('[REDACTED]'));
      expect(safe, contains('[EMAIL_REDACTED]'));
      expect(safe, contains('[PHONE_REDACTED]'));
    });
  });

  group('Production CRUDs & CSV export', () {
    test('exports orders to RFC-4180 CSV with exact PEN formatting', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final orders = container.read(ordersProvider);
      final csv = const BuildSalesReportUseCase().buildOrdersCsv(orders);

      expect(
        csv,
        startsWith(
          'Codigo,Cliente,Modalidad,EstadoPedido,EstadoPago,ReferenciaPago,TotalPEN,Fecha',
        ),
      );
      expect(csv, contains('"PED-1042"'));
      expect(csv, contains('36.00'));
    });

    test(
      'supports multi-item order creation with accurate integer total',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final products = container.read(catalogProvider).products;
        final res = await container
            .read(ordersProvider.notifier)
            .createMultiItemOrder(
              customerName: 'Rosa Quispe',
              customerPhone: '+51999111222',
              fulfillmentType: 'Delivery local',
              deliveryAddress: 'Av. Mariscal Cáceres 450',
              notes: 'Sin ají',
              lines: [
                (product: products[0], quantity: 2),
                (product: products[4], quantity: 1),
              ],
            );

        expect(res.isSuccess, isTrue);
        final created = res.valueOrNull!;
        expect(created.items.length, 2);
        expect(
          created.totalMinor,
          products[0].priceMinor * 2 + products[4].priceMinor,
        );
        expect(created.deliveryAddress, 'Av. Mariscal Cáceres 450');
      },
    );

    test(
      'supports editing/deleting catalog items, categories, FAQs and welcome message',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final catalogCtrl = container.read(catalogProvider.notifier);
        final catRes = await catalogCtrl.createCategory('Postres');
        expect(catRes.isSuccess, isTrue);
        final newCat = catRes.valueOrNull!;

        final firstProd = container.read(catalogProvider).products.first;
        final editRes = await catalogCtrl.updateProduct(
          existing: firstProd,
          name: 'Hamburguesa Especial',
          description: 'Receta renovada',
          priceMinor: 2100,
          categoryId: newCat.id,
        );
        expect(editRes.isSuccess, isTrue);
        expect(
          container
              .read(catalogProvider)
              .products
              .firstWhere((p) => p.id == firstProd.id)
              .priceMinor,
          2100,
        );

        final delProdRes = await catalogCtrl.deleteProduct(firstProd.id);
        expect(delProdRes.isSuccess, isTrue);
        expect(
          container
              .read(catalogProvider)
              .products
              .any((p) => p.id == firstProd.id),
          isFalse,
        );

        final settingsCtrl = container.read(businessSettingsProvider.notifier);
        final faqEditRes = await settingsCtrl.updateFaq(
          index: 0,
          question: '¿Tienen delivery?',
          answer: 'Sí, en toda la zona urbana.',
        );
        expect(faqEditRes.isSuccess, isTrue);

        final faqDelRes = await settingsCtrl.deleteFaq(0);
        expect(faqDelRes.isSuccess, isTrue);

        final autoRes = await container
            .read(automationConfigProvider.notifier)
            .setWelcomeMessage('Hola, bienvenido a nuestra tienda oficial.');
        expect(autoRes.isSuccess, isTrue);
        expect(
          container.read(automationConfigProvider).welcomeMessage,
          'Hola, bienvenido a nuestra tienda oficial.',
        );
      },
    );
  });

  group('Production DEMO gating', () {
    testWidgets('hides DEMO banners and simulation controls in prod mode', (
      tester,
    ) async {
      const prodConfig = AppConfig(
        environment: AppEnvironment.prod,
        supabaseUrl: '',
        supabaseAnonKey: '',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appConfigProvider.overrideWithValue(prodConfig)],
          child: const InblyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // En modo prod no aparece banner DEMO LOCAL.
      expect(find.textContaining('MODO DEMO LOCAL'), findsNothing);

      // En Detalle de Pedido no aparecen botones de simulación de pago.
      await tester.tap(find.text('Pedidos').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('PED-1042'));
      await tester.pumpAndSettle();

      expect(find.text('Simular pago correcto'), findsNothing);
      expect(find.text('Simular monto distinto'), findsNothing);
      expect(find.text('Generar cobro Culqi'), findsOneWidget);
      expect(find.text('Verificar pago'), findsOneWidget);
    });
  });
}
