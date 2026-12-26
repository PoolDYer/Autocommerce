import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/auth_events.dart';
import '../domain/auth_session.dart';

class AuthController extends Notifier<DemoSession?> {
  @override
  DemoSession? build() {
    final repo = ref.read(authRepositoryProvider);
    if (repo.isSimulated) {
      return repo.createDemoSession();
    }
    unawaited(_restoreRemoteSession());
    return null;
  }

  Future<void> _restoreRemoteSession() async {
    final restored = await ref.read(authRepositoryProvider).restoreSession();
    if (restored != null) {
      state = restored;
    }
  }

  void signInDemo({UserRole role = UserRole.owner}) {
    final repo = ref.read(authRepositoryProvider);
    if (!repo.isSimulated) return;
    state = repo.createDemoSession(role: role);
  }

  Future<Result<DemoSession>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithPassword(email: email, password: password);
    result.fold(onSuccess: (session) => state = session, onFailure: (_) {});
    return result;
  }

  Future<Result<DemoSession>> signUpWithPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .signUpWithPassword(
          email: email,
          password: password,
          displayName: displayName,
        );
    result.fold(onSuccess: (session) => state = session, onFailure: (_) {});
    return result;
  }

  Future<Result<void>> sendPasswordResetEmail(String email) {
    return ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
  }

  Future<Result<DemoSession>> completeOnboarding({
    required String businessName,
    required String businessType,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo.isSimulated) {
      return updateBusinessName(businessName);
    }

    final current = state;
    if (current != null && current.businessId.isNotEmpty) {
      final updateRes = await repo.updateBusinessNameRemote(
        businessId: current.businessId,
        businessName: businessName,
      );
      return updateRes.fold(
        onSuccess: (_) {
          final updated = current.copyWith(
            businessName: businessName.trim(),
            onboardingCompleted: true,
          );
          state = updated;
          return Success(updated);
        },
        onFailure: Failure.new,
      );
    }

    final result = await repo.createBusinessOnboarding(
      businessName: businessName,
      businessType: businessType,
      address: address,
      supportsPickup: supportsPickup,
      supportsDelivery: supportsDelivery,
    );
    result.fold(onSuccess: (session) => state = session, onFailure: (_) {});
    return result;
  }

  void switchRole(UserRole role) {
    final repo = ref.read(authRepositoryProvider);
    if (!repo.isSimulated) return;
    final nextSession = repo.createDemoSession(role: role);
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

  Future<Result<void>> requestAccountDeletion({
    required String confirmation,
    required String reason,
  }) async {
    final res = await ref
        .read(authRepositoryProvider)
        .requestAccountDeletion(confirmation: confirmation, reason: reason);
    res.fold(onSuccess: (_) => state = null, onFailure: (_) {});
    return res;
  }

  void signOut() {
    unawaited(ref.read(authRepositoryProvider).signOutRemote());
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthController, DemoSession?>(
  AuthController.new,
);
