import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';

/// Instantánea de derechos y consumo mensual de suscripción (Secciones 5 y 12).
class BillingSnapshot {
  const BillingSnapshot({
    required this.activeTier,
    required this.usedMonthlyAutoReplies,
    required this.usedMonthlyOrders,
    required this.resetDateLabel,
    required this.isSimulated,
    this.subscriptionStateLabel = 'Activa',
    this.expiresAtLabel,
  });

  final PlanTier activeTier;
  final int usedMonthlyAutoReplies;
  final int usedMonthlyOrders;
  final String resetDateLabel;
  final bool isSimulated;
  final String subscriptionStateLabel;
  final String? expiresAtLabel;

  PlanQuotaPolicy get quotaPolicy => PlanQuotaPolicy.forTier(activeTier);

  double get autoRepliesProgress =>
      (usedMonthlyAutoReplies / quotaPolicy.maxMonthlyAutoReplies).clamp(
        0.0,
        1.0,
      );

  double get ordersProgress =>
      (usedMonthlyOrders / quotaPolicy.maxMonthlyOrders).clamp(0.0, 1.0);
}

/// Puerto de suscripciones (DIP — Fake en local, Google Play Billing + backend en staging/prod).
abstract interface class BillingGateway {
  BillingSnapshot loadCurrentSnapshot();
  List<PlanQuotaPolicy> listAvailablePlans();

  Future<Result<BillingSnapshot>> fetchCurrentSnapshot(String businessId);

  Future<Result<BillingSnapshot>> purchasePlan({
    required String businessId,
    required PlanTier tier,
  });

  Future<Result<BillingSnapshot>> restorePurchases(String businessId);
}
