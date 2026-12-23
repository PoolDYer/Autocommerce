import '../../../core/domain/money.dart';
import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../payments/domain/payment_gateway.dart';
import '../../payments/domain/payment_models.dart';
import '../../payments/domain/payment_state_machine.dart';
import '../domain/order_models.dart';
import '../domain/order_state_machine.dart';

/// Caso de uso: crear pedido manual o desde automatización con snapshots de precio
/// y total calculado con [Money] (Sección 7.2 / Fase 3).
final class CreateOrderUseCase {
  const CreateOrderUseCase(this._paymentGateway);

  final PaymentGateway _paymentGateway;

  Result<OrderRecord> execute({
    required String businessId,
    required String customerName,
    required String fulfillmentType,
    required CatalogProduct product,
    required int quantity,
    required int existingOrdersCount,
    required PlanQuotaPolicy quotaPolicy,
    OrderState initialState = OrderState.awaitingPayment,
  }) {
    final trimmedCustomer = customerName.trim();
    if (trimmedCustomer.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre del cliente.'),
      );
    }
    if (!product.available) {
      return Failure(
        ValidationAppError(
          'El producto "${product.name}" no está disponible en este momento.',
        ),
      );
    }
    if (quantity <= 0 || quantity > 50) {
      return const Failure(
        ValidationAppError('La cantidad debe estar entre 1 y 50 unidades.'),
      );
    }
    if (!quotaPolicy.canCreateAnotherOrder(existingOrdersCount)) {
      return Failure(
        PlanLimitAppError(
          'Límite mensual de pedidos alcanzado (${quotaPolicy.maxMonthlyOrders}).',
        ),
      );
    }

    final item = OrderItem(
      productId: product.id,
      nameSnapshot: product.name,
      unitPriceMinor: product.priceMinor,
      quantity: quantity,
    );
    final total = item.subtotal;
    final seq = 1043 + existingOrdersCount;
    final orderId = 'ord-$seq';
    final paymentResult = _paymentGateway.createPaymentAttempt(
      businessId: businessId,
      orderId: orderId,
      amount: total,
      idempotencyKey: 'pay-$orderId',
    );

    return paymentResult.map(
      (payment) => OrderRecord(
        id: orderId,
        businessId: businessId,
        code: 'PED-$seq',
        customerName: trimmedCustomer,
        fulfillmentType: fulfillmentType,
        state: initialState,
        items: [item],
        payment: payment,
        updatedAtLabel: 'Ahora',
      ),
    );
  }
}

/// Caso de uso: transicionar el estado de un pedido aplicando [OrderStateMachine].
final class TransitionOrderStateUseCase {
  const TransitionOrderStateUseCase();

  Result<OrderRecord> execute({
    required List<OrderRecord> orders,
    required String orderId,
    required OrderState nextState,
  }) {
    final match = orders.where((o) => o.id == orderId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Pedido no encontrado.'));
    }

    return OrderStateMachine.transition(
      order: match.first,
      nextState: nextState,
    );
  }
}

/// Caso de uso: conciliar manualmente un pago aplicando [PaymentStateMachine].
final class ReconcileOrderPaymentUseCase {
  const ReconcileOrderPaymentUseCase();

  Result<OrderRecord> execute({
    required List<OrderRecord> orders,
    required String orderId,
    required String reason,
  }) {
    final match = orders.where((o) => o.id == orderId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Pedido no encontrado.'));
    }

    final target = match.first;
    final paymentResult = PaymentStateMachine.reconcileManually(
      current: target.payment,
      reason: reason,
    );

    return paymentResult.map(
      (updatedPayment) =>
          target.copyWith(payment: updatedPayment, updatedAtLabel: 'Ahora'),
    );
  }
}

/// Caso de uso (Fase 6): reconciliar evento autoritativo simulado del proveedor de pagos.
///
/// Valida monto exacto, moneda PEN y referencia; ante cualquier discrepancia envía a `manualReview`.
final class VerifyProviderPaymentUseCase {
  const VerifyProviderPaymentUseCase();

  Result<OrderRecord> execute({
    required List<OrderRecord> orders,
    required String orderId,
    required Money providerAmount,
    required String providerReference,
    required String providerStatus,
  }) {
    final match = orders.where((o) => o.id == orderId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Pedido no encontrado.'));
    }

    final target = match.first;
    final PaymentState resolvedPaymentState;
    String? note;

    if (providerStatus == 'expired') {
      resolvedPaymentState = PaymentState.expired;
      note = 'Enlace/QR expirado en el proveedor sandbox.';
    } else if (providerStatus == 'failed') {
      resolvedPaymentState = PaymentState.failed;
      note = 'Pago rechazado por el proveedor sandbox.';
    } else {
      final matchesExactly =
          providerStatus == 'paid' &&
          providerAmount == target.totalMoney &&
          providerReference == target.payment.reference;

      if (matchesExactly) {
        resolvedPaymentState = PaymentState.verified;
        note = 'Verificado por consulta autoritativa al proveedor sandbox.';
      } else {
        resolvedPaymentState = PaymentState.manualReview;
        note =
            'Discrepancia detectada (esperado ${target.totalMoney.format()}, '
            'recibido ${providerAmount.format()}). Enviado a revisión manual.';
      }
    }

    if (!target.payment.state.allowedNextStates.contains(
      resolvedPaymentState,
    )) {
      return Failure(
        InvalidStateTransitionError(
          'El pago ya está en estado "${target.payment.state.displayLabel}".',
        ),
      );
    }

    final nextOrderState =
        resolvedPaymentState == PaymentState.verified &&
            target.state.allowedNextStates.contains(OrderState.paid)
        ? OrderState.paid
        : target.state;

    return Success(
      target.copyWith(
        state: nextOrderState,
        payment: target.payment.copyWith(
          state: resolvedPaymentState,
          reconciliationNote: note,
        ),
        updatedAtLabel: 'Ahora',
      ),
    );
  }
}
