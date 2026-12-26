import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/application/auth_controller.dart';
import '../domain/billing_models.dart';

class BillingController extends Notifier<BillingSnapshot> {
  @override
  BillingSnapshot build() {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);
    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }
    return ref.read(billingGatewayProvider).loadCurrentSnapshot();
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    final res = await ref
        .read(billingGatewayProvider)
        .fetchCurrentSnapshot(businessId);
    res.fold(onSuccess: (snap) => state = snap, onFailure: (_) {});
  }

  /// Consume una respuesta automática respetando la cuota mensual del plan activo.
  Result<BillingSnapshot> consumeAutoReply() {
    if (!state.quotaPolicy.canSendAnotherAutoReply(
      state.usedMonthlyAutoReplies,
    )) {
      return Failure(
        PlanLimitAppError(
          'Cuota mensual de respuestas automáticas alcanzada '
          '(${state.quotaPolicy.maxMonthlyAutoReplies}).',
        ),
      );
    }

    final updated = BillingSnapshot(
      activeTier: state.activeTier,
      usedMonthlyAutoReplies: state.usedMonthlyAutoReplies + 1,
      usedMonthlyOrders: state.usedMonthlyOrders,
      resetDateLabel: state.resetDateLabel,
      isSimulated: state.isSimulated,
      subscriptionStateLabel: state.subscriptionStateLabel,
      expiresAtLabel: state.expiresAtLabel,
    );
    state = updated;
    return Success(updated);
  }

  /// Simula cambio de plan exclusivamente en entorno DEMO local (sin cobro real).
  void simulatePlanChange(PlanTier tier) {
    if (!state.isSimulated) {
      return;
    }
    state = BillingSnapshot(
      activeTier: tier,
      usedMonthlyAutoReplies: state.usedMonthlyAutoReplies,
      usedMonthlyOrders: state.usedMonthlyOrders,
      resetDateLabel: state.resetDateLabel,
      isSimulated: state.isSimulated,
    );
  }

  /// Inicia flujo real de suscripción con Google Play Billing y verificación server-side.
  Future<Result<BillingSnapshot>> purchasePlan(PlanTier tier) async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    final res = await ref
        .read(billingGatewayProvider)
        .purchasePlan(businessId: businessId, tier: tier);
    res.fold(onSuccess: (snap) => state = snap, onFailure: (_) {});
    return res;
  }

  Future<Result<BillingSnapshot>> restorePurchases() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    final res = await ref
        .read(billingGatewayProvider)
        .restorePurchases(businessId);
    res.fold(onSuccess: (snap) => state = snap, onFailure: (_) {});
    return res;
  }
}

final billingSnapshotProvider =
    NotifierProvider<BillingController, BillingSnapshot>(BillingController.new);

final availablePlansProvider = Provider<List<PlanQuotaPolicy>>(
  (ref) => ref.watch(billingGatewayProvider).listAvailablePlans(),
);

final activePlanQuotaPolicyProvider = Provider<PlanQuotaPolicy>(
  (ref) => ref.watch(billingSnapshotProvider).quotaPolicy,
);
