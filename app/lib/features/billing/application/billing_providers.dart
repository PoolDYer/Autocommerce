import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/billing_models.dart';

class BillingController extends Notifier<BillingSnapshot> {
  @override
  BillingSnapshot build() {
    return ref.read(billingGatewayProvider).loadCurrentSnapshot();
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
}

final billingSnapshotProvider =
    NotifierProvider<BillingController, BillingSnapshot>(BillingController.new);

final availablePlansProvider = Provider<List<PlanQuotaPolicy>>(
  (ref) => ref.watch(billingGatewayProvider).listAvailablePlans(),
);

final activePlanQuotaPolicyProvider = Provider<PlanQuotaPolicy>(
  (ref) => ref.watch(billingSnapshotProvider).quotaPolicy,
);
