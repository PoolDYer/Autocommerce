import '../domain/auth_session.dart';

/// Adaptador Fake en memoria para Fase 1 y pruebas automatizadas.
final class FakeAuthRepository implements AuthRepository {
  const FakeAuthRepository();

  @override
  DemoSession createDemoSession({UserRole role = UserRole.owner}) {
    return DemoSession(
      userId: role == UserRole.owner ? 'demo-owner-01' : 'demo-operator-01',
      displayName: role == UserRole.owner
          ? 'María Quispe (DEMO)'
          : 'Carlos Mendoza (DEMO)',
      email: role == UserRole.owner
          ? 'propietario@saborhuamanga.demo'
          : 'operador@saborhuamanga.demo',
      businessId: 'biz-ayacucho-demo-01',
      businessName: 'Sabor Huamanga (DEMO)',
      role: role,
      onboardingCompleted: true,
    );
  }
}
