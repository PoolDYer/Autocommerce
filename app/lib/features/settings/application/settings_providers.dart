import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/domain/order_models.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/business_settings_models.dart';

class BusinessSettingsController extends Notifier<BusinessSettingsSnapshot> {
  @override
  BusinessSettingsSnapshot build() {
    return ref.read(businessSettingsRepositoryProvider).loadSettings();
  }

  Result<BusinessSettingsSnapshot> addFaq({
    required String question,
    required String answer,
  }) {
    final q = question.trim();
    final a = answer.trim();
    if (q.isEmpty || a.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa pregunta y respuesta para el FAQ.'),
      );
    }

    final updated = BusinessSettingsSnapshot(
      address: state.address,
      fulfillmentModesLabel: state.fulfillmentModesLabel,
      timezone: state.timezone,
      hours: state.hours,
      faqs: [
        BusinessFaqEntry(question: q, answer: a),
        ...state.faqs,
      ],
    );
    state = updated;
    return Success(updated);
  }
}

final businessSettingsProvider =
    NotifierProvider<BusinessSettingsController, BusinessSettingsSnapshot>(
      BusinessSettingsController.new,
    );

/// Caso de uso / Read Model para calcular reportes de ventas sin lógica en UI.
final class BuildSalesReportUseCase {
  const BuildSalesReportUseCase();

  SalesReportSummary execute(List<OrderRecord> orders) {
    final verifiedSales = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.verified ||
              o.payment.state == PaymentState.reconciledManually,
        )
        .fold<Money>(Money.zeroPen, (sum, o) => sum + o.totalMoney);

    final pendingPaymentsAmount = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.pending ||
              o.payment.state == PaymentState.manualReview,
        )
        .fold<Money>(Money.zeroPen, (sum, o) => sum + o.totalMoney);

    return SalesReportSummary(
      verifiedSales: verifiedSales,
      pendingPaymentsAmount: pendingPaymentsAmount,
      totalOrdersCount: orders.length,
    );
  }
}

final salesReportProvider = Provider<SalesReportSummary>((ref) {
  final orders = ref.watch(ordersProvider);
  return const BuildSalesReportUseCase().execute(orders);
});
