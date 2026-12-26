import '../../../core/domain/money.dart';

/// Modelo de lectura inmutable del Dashboard (Read Model / Facade).
class DashboardSummary {
  const DashboardSummary({
    required this.verifiedSales,
    required this.activeOrdersCount,
    required this.pendingPaymentsCount,
    required this.conversationsCount,
    required this.pendingHandoffsCount,
    required this.usedMonthlyAutoReplies,
    required this.maxMonthlyAutoReplies,
    required this.planDisplayLabel,
  });

  final Money verifiedSales;
  final int activeOrdersCount;
  final int pendingPaymentsCount;
  final int conversationsCount;
  final int pendingHandoffsCount;
  final int usedMonthlyAutoReplies;
  final int maxMonthlyAutoReplies;
  final String planDisplayLabel;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardSummary &&
          verifiedSales == other.verifiedSales &&
          activeOrdersCount == other.activeOrdersCount &&
          pendingPaymentsCount == other.pendingPaymentsCount &&
          conversationsCount == other.conversationsCount &&
          pendingHandoffsCount == other.pendingHandoffsCount &&
          usedMonthlyAutoReplies == other.usedMonthlyAutoReplies &&
          maxMonthlyAutoReplies == other.maxMonthlyAutoReplies &&
          planDisplayLabel == other.planDisplayLabel;

  @override
  int get hashCode => Object.hash(
    verifiedSales,
    activeOrdersCount,
    pendingPaymentsCount,
    conversationsCount,
    pendingHandoffsCount,
    usedMonthlyAutoReplies,
    maxMonthlyAutoReplies,
    planDisplayLabel,
  );
}
