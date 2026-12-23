import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../auth/application/auth_controller.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../domain/order_events.dart';
import '../domain/order_models.dart';
import 'order_use_cases.dart';

class OrdersController extends Notifier<List<OrderRecord>> {
  static const _transitionUseCase = TransitionOrderStateUseCase();
  static const _reconcileUseCase = ReconcileOrderPaymentUseCase();
  static const _verifyProviderUseCase = VerifyProviderPaymentUseCase();

  @override
  List<OrderRecord> build() {
    return ref.read(orderRepositoryProvider).loadOrders();
  }

  Result<OrderRecord> createOrder({
    required String customerName,
    required String fulfillmentType,
    required CatalogProduct product,
    required int quantity,
  }) {
    final useCase = CreateOrderUseCase(ref.read(paymentGatewayProvider));
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    final quotaPolicy = ref.read(activePlanQuotaPolicyProvider);

    final result = useCase.execute(
      businessId: businessId,
      customerName: customerName,
      fulfillmentType: fulfillmentType,
      product: product,
      quantity: quantity,
      existingOrdersCount: state.length,
      quotaPolicy: quotaPolicy,
    );

    return result.fold(
      onSuccess: (created) {
        state = [created, ...state];
        return Success(created);
      },
      onFailure: Failure.new,
    );
  }

  Result<OrderRecord> transitionOrder(String orderId, OrderState nextState) {
    final previous = state.where((o) => o.id == orderId).firstOrNull;
    final result = _transitionUseCase.execute(
      orders: state,
      orderId: orderId,
      nextState: nextState,
    );

    return result.fold(
      onSuccess: (updated) {
        state = [
          for (final order in state)
            if (order.id == orderId) updated else order,
        ];
        if (previous != null) {
          ref
              .read(domainEventBusProvider)
              .publish(
                OrderTransitionedEvent(
                  occurredAtUtc: DateTime.now().toUtc(),
                  businessId: updated.businessId,
                  orderId: updated.id,
                  previousState: previous.state,
                  nextState: updated.state,
                ),
              );
        }
        return Success(updated);
      },
      onFailure: Failure.new,
    );
  }

  Result<OrderRecord> reconcileManually(String orderId, String reason) {
    final result = _reconcileUseCase.execute(
      orders: state,
      orderId: orderId,
      reason: reason,
    );

    return result.fold(
      onSuccess: (updated) {
        state = [
          for (final order in state)
            if (order.id == orderId) updated else order,
        ];
        ref
            .read(domainEventBusProvider)
            .publish(
              PaymentManuallyReconciledEvent(
                occurredAtUtc: DateTime.now().toUtc(),
                businessId: updated.businessId,
                orderId: updated.id,
                reason: reason.trim(),
              ),
            );
        return Success(updated);
      },
      onFailure: Failure.new,
    );
  }

  Result<OrderRecord> simulateProviderVerification({
    required String orderId,
    required Money providerAmount,
    required String providerReference,
    required String providerStatus,
  }) {
    final result = _verifyProviderUseCase.execute(
      orders: state,
      orderId: orderId,
      providerAmount: providerAmount,
      providerReference: providerReference,
      providerStatus: providerStatus,
    );

    return result.fold(
      onSuccess: (updated) {
        state = [
          for (final order in state)
            if (order.id == orderId) updated else order,
        ];
        return Success(updated);
      },
      onFailure: Failure.new,
    );
  }
}

final ordersProvider = NotifierProvider<OrdersController, List<OrderRecord>>(
  OrdersController.new,
);
