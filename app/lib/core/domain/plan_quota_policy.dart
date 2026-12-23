import 'money.dart';

/// Niveles de suscripción definidos en la Sección 5 del Plan Maestro.
enum PlanTier {
  free,
  proMonthly,
  proAnnual;

  String get displayLabel => switch (this) {
    PlanTier.free => 'Gratis',
    PlanTier.proMonthly => 'Mensual Pro',
    PlanTier.proAnnual => 'Anual Pro',
  };
}

/// Política centralizada de cuotas comerciales (Specification / Policy Pattern).
///
/// En Fases 2–8 el servidor es la autoridad definitiva; esta política evita
/// duplicar números mágicos (20, 50, 30, 200, 500, 300) en múltiples pantallas.
final class PlanQuotaPolicy {
  const PlanQuotaPolicy({
    required this.tier,
    required this.maxBusinesses,
    required this.maxUsers,
    required this.maxActiveProducts,
    required this.maxMonthlyAutoReplies,
    required this.maxMonthlyOrders,
    required this.referencePrice,
    required this.cadenceLabel,
  });

  factory PlanQuotaPolicy.forTier(PlanTier tier) => switch (tier) {
    PlanTier.free => const PlanQuotaPolicy(
      tier: PlanTier.free,
      maxBusinesses: 1,
      maxUsers: 1,
      maxActiveProducts: 20,
      maxMonthlyAutoReplies: 50,
      maxMonthlyOrders: 30,
      referencePrice: Money.zeroPen,
      cadenceLabel: 'Sin método de pago',
    ),
    PlanTier.proMonthly => const PlanQuotaPolicy(
      tier: PlanTier.proMonthly,
      maxBusinesses: 1,
      maxUsers: 3,
      maxActiveProducts: 200,
      maxMonthlyAutoReplies: 500,
      maxMonthlyOrders: 300,
      referencePrice: Money.pen(3990),
      cadenceLabel: 'Google Play Billing (Fase 8)',
    ),
    PlanTier.proAnnual => const PlanQuotaPolicy(
      tier: PlanTier.proAnnual,
      maxBusinesses: 1,
      maxUsers: 3,
      maxActiveProducts: 200,
      maxMonthlyAutoReplies: 500,
      maxMonthlyOrders: 300,
      referencePrice: Money.pen(37990),
      cadenceLabel: 'Renovación anual con reinicio mensual de cuota',
    ),
  };

  final PlanTier tier;
  final int maxBusinesses;
  final int maxUsers;
  final int maxActiveProducts;
  final int maxMonthlyAutoReplies;
  final int maxMonthlyOrders;
  final Money referencePrice;
  final String cadenceLabel;

  bool canActivateAnotherProduct(int currentActiveProducts) =>
      currentActiveProducts < maxActiveProducts;

  bool canSendAnotherAutoReply(int currentMonthlyReplies) =>
      currentMonthlyReplies < maxMonthlyAutoReplies;

  bool canCreateAnotherOrder(int currentMonthlyOrders) =>
      currentMonthlyOrders < maxMonthlyOrders;
}
