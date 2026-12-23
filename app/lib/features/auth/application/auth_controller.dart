import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/auth_events.dart';
import '../domain/auth_session.dart';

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
    final nextSession = ref
        .read(authRepositoryProvider)
        .createDemoSession(role: role);
    state = nextSession;
    ref
        .read(domainEventBusProvider)
        .publish(
          RoleSwitchedEvent(
            occurredAtUtc: DateTime.now().toUtc(),
            businessId: nextSession.businessId,
            newRole: role,
          ),
        );
  }

  Result<DemoSession> updateBusinessName(String name) {
    final current = state;
    if (current == null) {
      return const Failure(SessionExpiredAppError());
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre de tu negocio.'),
      );
    }

    final updated = current.copyWith(
      businessName: trimmed,
      onboardingCompleted: true,
    );
    state = updated;
    ref
        .read(domainEventBusProvider)
        .publish(
          BusinessNameUpdatedEvent(
            occurredAtUtc: DateTime.now().toUtc(),
            businessId: updated.businessId,
            newName: trimmed,
          ),
        );
    return Success(updated);
  }

  void signOut() {
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthController, DemoSession?>(
  AuthController.new,
);
