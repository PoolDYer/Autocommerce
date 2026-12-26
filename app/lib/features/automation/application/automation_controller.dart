import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/application/auth_controller.dart';
import '../domain/automation_models.dart';

class AutomationController extends Notifier<AutomationConfig> {
  @override
  AutomationConfig build() {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);
    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }
    return ref.read(automationRepositoryProvider).loadConfig();
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    final res = await ref
        .read(automationRepositoryProvider)
        .fetchConfig(businessId);
    res.fold(onSuccess: (cfg) => state = cfg, onFailure: (_) {});
  }

  void setEnabled(bool enabled) {
    final next = state.copyWith(enabled: enabled);
    state = next;
    _persistIfRemote(next);
  }

  void setOnlyDuringBusinessHours(bool onlyDuringHours) {
    final next = state.copyWith(onlyDuringBusinessHours: onlyDuringHours);
    state = next;
    _persistIfRemote(next);
  }

  Future<Result<AutomationConfig>> setWelcomeMessage(String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('El mensaje de bienvenida no puede estar vacío.'),
      );
    }
    final next = state.copyWith(welcomeMessage: trimmed);
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      final res = await ref
          .read(automationRepositoryProvider)
          .saveConfig(businessId: businessId, config: next);
      if (res.isFailure) return res;
    }
    state = next;
    return Success(next);
  }

  void _persistIfRemote(AutomationConfig next) {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      unawaited(
        ref
            .read(automationRepositoryProvider)
            .saveConfig(businessId: businessId, config: next),
      );
    }
  }
}

final automationConfigProvider =
    NotifierProvider<AutomationController, AutomationConfig>(
      AutomationController.new,
    );
