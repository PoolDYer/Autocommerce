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
}
