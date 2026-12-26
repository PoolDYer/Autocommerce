import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inbly/app/app.dart';
import 'package:inbly/app/app_shell.dart';
import 'package:inbly/core/domain/money.dart';
import 'package:inbly/features/dashboard/domain/dashboard_summary.dart';

void main() {
  testWidgets('Tab motion keeps branch subtrees mounted', (tester) async {
    final builds = [0, 0, 0];
    final branches = [
      for (var i = 0; i < builds.length; i++)
        Builder(
          builder: (_) {
            builds[i]++;
            return Text('Page $i');
          },
        ),
    ];

    Widget shell(int index) => MaterialApp(
      home: BranchSwitcher(
        index: index,
        branches: branches,
        onSelectBranch: (_) {},
      ),
    );

    await tester.pumpWidget(shell(0));
    await tester.pumpWidget(shell(1));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
    expect(find.text('Page 1'), findsOneWidget);
    expect(builds, [1, 1, 1]);

    await tester.drag(find.text('Page 1'), const Offset(-65, 0));
    await tester.pumpAndSettle();
    expect(find.text('Page 1'), findsOneWidget);
    expect(builds, [1, 1, 1]);
  });

  testWidgets(
    'Cancelled horizontal swipe snaps back smoothly without changing tab',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: InblyApp()));
      await tester.pumpAndSettle();
      expect(find.text('Resumen operativo de hoy'), findsOneWidget);

      // Drag slightly left (< 24% width) and release slowly: must snap back.
      await tester.drag(
        find.text('Resumen operativo de hoy'),
        const Offset(-65, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resumen operativo de hoy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Interactive swipe, detail push, edge-swipe cancel and edge-swipe pop stay smooth',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 820);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: InblyApp()));
      await tester.pumpAndSettle();

      // Swipe from Inicio -> Chats -> Pedidos.
      await tester.fling(
        find.text('Resumen operativo de hoy'),
        const Offset(-280, 0),
        900,
      );
      await tester.pumpAndSettle();
      expect(find.text('Lucía Paredes (DEMO)'), findsOneWidget);

      await tester.fling(
        find.text('Conversaciones'),
        const Offset(-280, 0),
        900,
      );
      await tester.pumpAndSettle();
      expect(find.text('PED-1042'), findsOneWidget);

      // Open Order detail with Hero transition.
      await tester.tap(find.text('PED-1042'));
      await tester.pumpAndSettle();
      expect(find.text('Pedido PED-1042'), findsOneWidget);

      // Partial left-edge drag (< 38%): snaps back and keeps detail open.
      await tester.dragFrom(const Offset(6, 400), const Offset(55, 0));
      await tester.pumpAndSettle();
      expect(find.text('Pedido PED-1042'), findsOneWidget);

      // Full left-edge drag (> 40%): pops smoothly back to Pedidos.
      await tester.dragFrom(const Offset(6, 400), const Offset(240, 0));
      await tester.pumpAndSettle();
      expect(find.text('PED-1042'), findsOneWidget);
      expect(find.text('Pedido PED-1042'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Fast scroll flings across main destinations complete cleanly without stutter errors',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(child: InblyApp()));
      await tester.pumpAndSettle();

      // Fling down and back up on Dashboard.
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, -450),
        1400,
      );
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 450),
        1400,
      );
      await tester.pumpAndSettle();

      // Switch to Catalog and fling through items.
      await tester.tap(find.text('Catálogo').last);
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, -350),
        1200,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  test(
    'DashboardSummary supports value equality to avoid redundant rebuilds',
    () {
      const a = DashboardSummary(
        verifiedSales: Money(minorUnits: 1500),
        activeOrdersCount: 4,
        pendingPaymentsCount: 2,
        conversationsCount: 3,
        pendingHandoffsCount: 1,
        usedMonthlyAutoReplies: 12,
        maxMonthlyAutoReplies: 50,
        planDisplayLabel: 'Gratis',
      );
      const b = DashboardSummary(
        verifiedSales: Money(minorUnits: 1500),
        activeOrdersCount: 4,
        pendingPaymentsCount: 2,
        conversationsCount: 3,
        pendingHandoffsCount: 1,
        usedMonthlyAutoReplies: 12,
        maxMonthlyAutoReplies: 50,
        planDisplayLabel: 'Gratis',
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    },
  );
}
