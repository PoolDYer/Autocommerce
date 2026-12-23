import 'package:autocommerce/app/app.dart';
import 'package:autocommerce/features/auth/data/fake_auth_repository.dart';
import 'package:autocommerce/features/auth/domain/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'renders DEMO banner and navigates across all 5 main destinations',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: AutoCommerceApp()));
      await tester.pumpAndSettle();

      // Banner DEMO visible en entorno local.
      expect(find.textContaining('MODO DEMO LOCAL'), findsOneWidget);
      expect(find.text('Resumen operativo de hoy'), findsOneWidget);

      // Navegación a Conversaciones
      await tester.tap(find.text('Conversaciones').last);
      await tester.pumpAndSettle();
      expect(find.text('Lucía Paredes (DEMO)'), findsOneWidget);

      // Navegación a Pedidos
      await tester.tap(find.text('Pedidos').last);
      await tester.pumpAndSettle();
      expect(find.text('PED-1042'), findsOneWidget);

      // Navegación a Catálogo
      await tester.tap(find.text('Catálogo').last);
      await tester.pumpAndSettle();
      expect(find.text('Hamburguesa Clásica Huamanga'), findsOneWidget);

      // Navegación a Negocio
      await tester.tap(find.text('Negocio').last);
      await tester.pumpAndSettle();
      expect(find.text('Configuración de negocio'), findsOneWidget);
    },
  );

  testWidgets('restricts operator role from managing billing screen', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(authSessionProvider.notifier).switchRole(UserRole.operator);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AutoCommerceApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Negocio').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Planes y consumo'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Planes y consumo'));
    await tester.pumpAndSettle();

    expect(
      find.text('Solo el Propietario gestiona suscripciones'),
      findsOneWidget,
    );
  });

  testWidgets(
    'preserves current route when switching roles and redirects on signOut',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: AutoCommerceApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Negocio').last);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cuenta y seguridad'));
      await tester.pumpAndSettle();

      expect(find.text('Cuenta y seguridad'), findsOneWidget);
      expect(find.text('María Quispe (DEMO)'), findsOneWidget);

      // Cambiar a Operador debe mantenernos en Cuenta y seguridad sin reiniciar a /inicio.
      await tester.tap(find.text('Operador'));
      await tester.pumpAndSettle();

      expect(find.text('Cuenta y seguridad'), findsOneWidget);
      expect(find.text('Carlos Mendoza (DEMO)'), findsOneWidget);

      // Cerrar sesión redirige automáticamente a la pantalla de autenticación.
      await tester.drag(find.byType(ListView), const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Bienvenido a AutoCommerce'), findsOneWidget);
    },
  );

  testWidgets('displays accurate banner for closed conversations', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: AutoCommerceApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Conversaciones').last);
    await tester.pumpAndSettle();

    // Filtrar por Cerradas para mostrar directamente la conversación cerrada.
    await tester.tap(find.text('Cerradas'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ana Torres (DEMO)'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Conversación cerrada'), findsOneWidget);
    expect(find.text('Reabrir con bot'), findsOneWidget);
  });

  testWidgets('validates product dialog inputs inline in catalog', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: AutoCommerceApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Catálogo').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Producto'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa el nombre del producto.'), findsOneWidget);
    expect(
      find.text('Ingresa un entero en céntimos (ej. 1500).'),
      findsOneWidget,
    );
  });
}
