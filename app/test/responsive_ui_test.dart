import 'package:inbly/app/app.dart';
import 'package:inbly/core/routing/app_router.dart';
import 'package:inbly/core/routing/app_routes.dart';
import 'package:inbly/features/conversations/application/conversations_controller.dart';
import 'package:inbly/features/orders/application/orders_controller.dart';
import 'package:inbly/core/errors/money_formatter.dart';
import 'package:inbly/shared/widgets/sales_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:inbly/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Plus Jakarta Sans',
    )..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'))).load();
  });
  testWidgets(
    'Compact navigation keeps order filters and restores search results',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 760);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(child: InblyApp()));
      await tester.pumpAndSettle();
      Future<void> select(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await select('Pedidos');
      await select('Por cobrar');
      expect(find.text('PED-1042'), findsOneWidget);
      expect(find.text('PED-1040'), findsNothing);
      await select('Chats');
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Sin conversaciones coincidentes'), findsOneWidget);
      await tester.tap(find.byTooltip('Limpiar búsqueda'));
      await tester.pumpAndSettle();
      expect(find.text('Lucía Paredes (DEMO)'), findsOneWidget);
      await select('Pedidos');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Por cobrar'))
            .selected,
        isTrue,
      );
      await select('Nuevo pedido');
      expect(find.text('Crear pedido'), findsOneWidget);
    },
  );

  testWidgets(
    'Dark theme on a narrow phone with larger type and reduced motion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 680);
      addTearDown(tester.view.reset);
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.dark;
      platform.textScaleFactorTestValue = 1.2;
      platform.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(platform.clearAllTestValues);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const InblyApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final router = container.read(appRouterProvider);
      for (final route in [
        AppRoutes.orders,
        AppRoutes.conversations,
        AppRoutes.catalog,
        AppRoutes.business,
        AppRoutes.orderDetail(container.read(ordersProvider).first.id),
        AppRoutes.conversationDetail(
          container.read(conversationsProvider).first.id,
        ),
        AppRoutes.onboarding,
        AppRoutes.automation,
        AppRoutes.businessConfig,
        AppRoutes.billing,
        AppRoutes.integrations,
        AppRoutes.reports,
        AppRoutes.accountSecurity,
        AppRoutes.help,
      ]) {
        router.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
      }
    },
  );
  testWidgets('Sales explorer switches chart and restores the current amount', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SalesChart(currentMinor: 0))),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text(MoneyFormatter.formatPen(0)), findsOneWidget);
    await tester.tap(find.byTooltip('Ver barras'));
    await tester.pumpAndSettle();
    final graph = find.byType(BarChart);
    expect(graph, findsOneWidget);
    await tester.tapAt(tester.getTopLeft(graph) + const Offset(14, 40));
    await tester.pumpAndSettle();
    expect(find.text(MoneyFormatter.formatPen(1200)), findsOneWidget);
    await tester.tap(find.byTooltip('Ver línea'));
    await tester.pumpAndSettle();
    expect(find.text(MoneyFormatter.formatPen(1200)), findsOneWidget);
    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    expect(find.text(MoneyFormatter.formatPen(0)), findsOneWidget);
  });
  for (final dark in [false, true]) {
    testWidgets('Filter labels contrast in ${dark ? "dark" : "light"} mode', (
      tester,
    ) async {
      final theme = dark ? AppTheme.dark() : AppTheme.light();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Wrap(
              children: [
                for (final selected in [true, false]) ...[
                  ChoiceChip(
                    label: Text('Pedido $selected'),
                    selected: selected,
                    onSelected: (_) {},
                  ),
                  FilterChip(
                    label: Text('Categoría $selected'),
                    selected: selected,
                    onSelected: (_) {},
                  ),
                ],
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final selected in [true, false]) {
        final bg = selected
            ? theme.chipTheme.selectedColor!
            : theme.chipTheme.backgroundColor!;
        for (final name in ['Pedido', 'Categoría']) {
          final label = find.text('$name $selected');
          final rich = tester.widget<RichText>(
            find.descendant(of: label, matching: find.byType(RichText)),
          );
          final foreground = rich.text.style!.color!;
          final lightness = [
            foreground.computeLuminance(),
            bg.computeLuminance(),
          ]..sort();
          expect(
            (lightness.last + .05) / (lightness.first + .05),
            greaterThanOrEqualTo(4.5),
            reason: '$name $selected',
          );
        }
      }
    });
  }
}
