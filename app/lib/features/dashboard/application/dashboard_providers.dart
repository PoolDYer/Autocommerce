import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/money.dart';
import '../../billing/application/billing_providers.dart';
import '../../billing/domain/billing_models.dart';
import '../../conversations/application/conversations_controller.dart';
import '../../conversations/domain/conversation_models.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/domain/order_models.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/dashboard_summary.dart';

/// Fachada / Caso de uso de lectura que agrega métricas entre módulos sin acoplar la UI.
final class BuildDashboardSummaryUseCase {
  const BuildDashboardSummaryUseCase();

  DashboardSummary execute({
    required List<ConversationThread> threads,
    required List<OrderRecord> orders,
    required BillingSnapshot billing,
  }) {
    final pendingHandoffs = threads
        .where((t) => t.state == ConversationState.humanHandoff)
        .length;

    final verifiedSales = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.verified ||
              o.payment.state == PaymentState.reconciledManually,
        )
        .fold<Money>(Money.zeroPen, (sum, o) => sum + o.totalMoney);

    final pendingPayments = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.pending ||
              o.payment.state == PaymentState.manualReview,
        )
        .length;

    return DashboardSummary(
      verifiedSales: verifiedSales,
      activeOrdersCount: orders.length,
      pendingPaymentsCount: pendingPayments,
      conversationsCount: threads.length,
      pendingHandoffsCount: pendingHandoffs,
      usedMonthlyAutoReplies: billing.usedMonthlyAutoReplies,
      maxMonthlyAutoReplies: billing.quotaPolicy.maxMonthlyAutoReplies,
      planDisplayLabel: billing.activeTier.displayLabel,
    );
  }
}

final dashboardSummaryProvider = Provider<DashboardSummary>((ref) {
  final threads = ref.watch(conversationsProvider);
  final orders = ref.watch(ordersProvider);
  final billing = ref.watch(billingSnapshotProvider);

  return const BuildDashboardSummaryUseCase().execute(
    threads: threads,
    orders: orders,
    billing: billing,
  );
});
