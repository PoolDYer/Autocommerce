import 'package:inbly/app/app.dart';
import 'package:inbly/core/theme/appearance.dart';
import 'package:inbly/shared/widgets/inbly_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Inbly opens once and remembers the theme without losing the order filter',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final overrides = [preferencesProvider.overrideWithValue(preferences)];
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const InblyApp()),
      );
      final launch = find.byKey(const ValueKey('inbly-launch'));
      expect(
        find.descendant(of: launch, matching: find.byType(InblyLogo)),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(launch, findsNothing);
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Pedidos').last);
      await tap(find.text('Por cobrar'));
      for (final (label, mode) in [
        ('Oscuro', ThemeMode.dark),
        ('Claro', ThemeMode.light),
        ('Sistema', ThemeMode.system),
      ]) {
        await tap(find.byTooltip('Apariencia'));
        await tap(find.text(label));
        expect(launch, findsNothing);
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Por cobrar'))
              .selected,
          isTrue,
        );
        final theme = Theme.of(tester.element(find.text('Por cobrar')));
        expect(
          theme.brightness,
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        final restored = ProviderContainer(overrides: overrides);
        expect(restored.read(appearanceProvider), mode);
        restored.dispose();
      }
    },
  );

  testWidgets('Reduced motion skips the launch overlay', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const ProviderScope(child: InblyApp()));
    expect(find.byKey(const ValueKey('inbly-launch')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(InblyLogo), findsWidgets);
  });

  testWidgets(
    'Launch screen displays brand tagline and supports interactive swipe between tabs',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: InblyApp()));
      expect(find.text('ASISTENTE COMERCIAL'), findsOneWidget);
      // Tapping launch gives interactive feedback without preventing finish.
      await tester.tap(find.byKey(const ValueKey('inbly-launch')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('inbly-launch')), findsNothing);
      expect(find.text('Resumen operativo de hoy'), findsOneWidget);

      // Interactive horizontal swipe from Inicio -> Conversaciones.
      await tester.fling(
        find.text('Resumen operativo de hoy'),
        const Offset(-320, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Lucía Paredes (DEMO)'), findsOneWidget);
    },
  );
}
