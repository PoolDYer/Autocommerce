import '../../../core/domain/plan_quota_policy.dart';

/// Instantánea de derechos y consumo mensual de suscripción (Secciones 5 y 12).
class BillingSnapshot {
  const BillingSnapshot({
    required this.activeTier,
    required this.usedMonthlyAutoReplies,
    required this.usedMonthlyOrders,
    required this.resetDateLabel,
    required this.isSimulated,
  });

  final PlanTier activeTier;
  final int usedMonthlyAutoReplies;
  final int usedMonthlyOrders;
  final String resetDateLabel;
  final bool isSimulated;

  PlanQuotaPolicy get quotaPolicy => PlanQuotaPolicy.forTier(activeTier);

  double get autoRepliesProgress =>
      (usedMonthlyAutoReplies / quotaPolicy.maxMonthlyAutoReplies).clamp(
        0.0,
        1.0,
      );

  double get ordersProgress =>
      (usedMonthlyOrders / quotaPolicy.maxMonthlyOrders).clamp(0.0, 1.0);
}

/// Puerto de suscripciones (DIP — sustituible por GooglePlayBillingGateway en Fase 8).
abstract interface class BillingGateway {
  BillingSnapshot loadCurrentSnapshot();
  List<PlanQuotaPolicy> listAvailablePlans();
}
