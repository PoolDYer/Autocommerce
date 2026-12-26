import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/result.dart';
import '../../auth/application/auth_controller.dart';
import '../domain/integration_models.dart';

class IntegrationsController extends Notifier<List<IntegrationSummary>> {
  @override
  List<IntegrationSummary> build() {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);
    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }
    return ref.read(integrationsRepositoryProvider).loadIntegrations();
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    final res = await ref
        .read(integrationsRepositoryProvider)
        .fetchIntegrations(businessId);
    res.fold(onSuccess: (items) => state = items, onFailure: (_) {});
  }

  Future<Result<IntegrationSummary>> saveConnection({
    required String channelType,
    required String externalAccountId,
    required bool connected,
  }) async {
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    final res = await ref
        .read(integrationsRepositoryProvider)
        .saveChannelConnection(
          businessId: businessId,
          channelType: channelType,
          externalAccountId: externalAccountId,
          connected: connected,
        );
    res.fold(
      onSuccess: (updated) {
        state = [
          for (final item in state)
            if (item.id == channelType) updated else item,
        ];
      },
      onFailure: (_) {},
    );
    return res;
  }
}

final integrationsProvider =
    NotifierProvider<IntegrationsController, List<IntegrationSummary>>(
      IntegrationsController.new,
    );
