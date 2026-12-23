import '../../../core/domain/plan_quota_policy.dart';
import '../domain/billing_models.dart';

final class FakeBillingGateway implements BillingGateway {
  const FakeBillingGateway();

  @override
  BillingSnapshot loadCurrentSnapshot() => const BillingSnapshot(
    activeTier: PlanTier.free,
    usedMonthlyAutoReplies: 12,
    usedMonthlyOrders: 8,
    resetDateLabel: '1 de cada mes (America/Lima)',
    isSimulated: true,
  );

  @override
  List<PlanQuotaPolicy> listAvailablePlans() => [
    PlanQuotaPolicy.forTier(PlanTier.free),
    PlanQuotaPolicy.forTier(PlanTier.proMonthly),
    PlanQuotaPolicy.forTier(PlanTier.proAnnual),
  ];
}
