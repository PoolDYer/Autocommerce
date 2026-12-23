import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_session.dart';

class FakeAuthRepository implements AuthRepository {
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

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return const FakeAuthRepository();
});

class AuthController extends Notifier<DemoSession?> {
  @override
  DemoSession? build() {
    // En Fase 1 arrancamos en sesión DEMO lista para explorar sin credenciales externas.
    return ref.read(authRepositoryProvider).createDemoSession();
  }

  void signInDemo({UserRole role = UserRole.owner}) {
    state = ref.read(authRepositoryProvider).createDemoSession(role: role);
  }

  void switchRole(UserRole role) {
    state = ref.read(authRepositoryProvider).createDemoSession(role: role);
  }

  void updateBusinessName(String name) {
    final current = state;
    if (current == null || name.trim().isEmpty) {
      return;
    }
    state = current.copyWith(
      businessName: name.trim(),
      onboardingCompleted: true,
    );
  }

  void signOut() {
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthController, DemoSession?>(
  AuthController.new,
);
