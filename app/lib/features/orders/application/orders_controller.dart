import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/application/auth_controller.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/order_events.dart';
import '../domain/order_models.dart';
import 'order_use_cases.dart';

class OrdersController extends Notifier<List<OrderRecord>> {
  static const _transitionUseCase = TransitionOrderStateUseCase();
  static const _reconcileUseCase = ReconcileOrderPaymentUseCase();
  static const _verifyProviderUseCase = VerifyProviderPaymentUseCase();

  @override
  List<OrderRecord> build() {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);
    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }
    return ref.read(orderRepositoryProvider).loadOrders();
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    final res = await ref.read(orderRepositoryProvider).fetchOrders(businessId);
    res.fold(onSuccess: (orders) => state = orders, onFailure: (_) {});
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

  Future<Result<OrderRecord>> createMultiItemOrder({
    required String customerName,
    required String fulfillmentType,
    required List<({CatalogProduct product, int quantity})> lines,
    String? customerPhone,
    String? deliveryAddress,
    String notes = '',
  }) async {
    final trimmedName = customerName.trim();
    if (trimmedName.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre del cliente.'),
      );
    }
    if (lines.isEmpty) {
      return const Failure(
        ValidationAppError('Agrega al menos un producto al pedido.'),
      );
    }

    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    final quotaPolicy = ref.read(activePlanQuotaPolicyProvider);
    if (!quotaPolicy.canCreateAnotherOrder(state.length)) {
      return Failure(
        PlanLimitAppError(
          'Límite mensual de pedidos alcanzado (${quotaPolicy.maxMonthlyOrders}).',
        ),
      );
    }

    final items = [
      for (final line in lines)
        OrderItem(
          productId: line.product.id,
          nameSnapshot: line.product.name,
          unitPriceMinor: line.product.priceMinor,
          quantity: line.quantity,
        ),
    ];

    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      final remote = await ref
          .read(orderRepositoryProvider)
          .createOrderRemote(
            businessId: businessId,
            customerName: trimmedName,
            fulfillmentType: fulfillmentType,
            items: items,
            customerPhone: customerPhone,
            deliveryAddress: deliveryAddress,
            notes: notes,
          );
      remote.fold(
        onSuccess: (created) => state = [created, ...state],
        onFailure: (_) {},
      );
      return remote;
    }

    final localRes = await ref
        .read(orderRepositoryProvider)
        .createOrderRemote(
          businessId: businessId,
          customerName: trimmedName,
          fulfillmentType: fulfillmentType,
          items: items,
          customerPhone: customerPhone,
          deliveryAddress: deliveryAddress,
          notes: notes,
        );
    localRes.fold(
      onSuccess: (created) => state = [created, ...state],
      onFailure: (_) {},
    );
    return localRes;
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
        if (ref.read(appConfigProvider).usesRemoteBackend &&
            updated.businessId.isNotEmpty) {
          unawaited(
            ref
                .read(orderRepositoryProvider)
                .transitionOrderRemote(
                  businessId: updated.businessId,
                  orderId: updated.id,
                  nextState: nextState,
                )
                .then((_) => refresh()),
          );
        }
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
        if (ref.read(appConfigProvider).usesRemoteBackend) {
          unawaited(
            ref
                .read(orderRepositoryProvider)
                .reconcileManuallyRemote(orderId: orderId, reason: reason)
                .then((_) => refresh()),
          );
        }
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

  Future<Result<PaymentSummary>> createRemotePaymentOrder(
    OrderRecord order,
  ) async {
    final res = await ref
        .read(paymentGatewayProvider)
        .createRemotePaymentOrder(
          businessId: order.businessId,
          orderId: order.id,
          amount: order.totalMoney,
        );
    res.fold(
      onSuccess: (payment) {
        state = [
          for (final o in state)
            if (o.id == order.id) o.copyWith(payment: payment) else o,
        ];
      },
      onFailure: (_) {},
    );
    return res;
  }

  Future<Result<PaymentState>> checkRemotePaymentStatus(
    OrderRecord order,
  ) async {
    final res = await ref
        .read(paymentGatewayProvider)
        .checkRemotePaymentStatus(
          businessId: order.businessId,
          orderId: order.id,
        );
    if (res.isSuccess) {
      await refresh();
    }
    return res;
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
