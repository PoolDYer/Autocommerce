import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/order_models.dart';

/// Adaptador real de pedidos contra PostgreSQL + RPCs transaccionales de Supabase.
final class SupabaseOrderRepository implements OrderRepository {
  const SupabaseOrderRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  List<OrderRecord> loadOrders() => const [];

  PaymentState _parsePaymentState(String? raw) => switch (raw) {
    'verified' => PaymentState.verified,
    'reconciled_manually' => PaymentState.reconciledManually,
    'manual_review' => PaymentState.manualReview,
    'expired' => PaymentState.expired,
    'failed' => PaymentState.failed,
    'refunded' => PaymentState.refunded,
    _ => PaymentState.pending,
  };

  OrderRecord _mapRow(Map<String, dynamic> row) {
    final itemsRaw = (row['order_items'] as List<dynamic>?) ?? const [];
    final paymentsRaw = (row['payment_attempts'] as List<dynamic>?) ?? const [];
    final latestPayment = paymentsRaw.isNotEmpty
        ? paymentsRaw.first as Map<String, dynamic>
        : null;

    final updatedAt = DateTime.tryParse((row['updated_at'] as String?) ?? '');
    final timeLabel = updatedAt == null
        ? 'Reciente'
        : '${updatedAt.toLocal().day.toString().padLeft(2, '0')}/${updatedAt.toLocal().month.toString().padLeft(2, '0')} · '
              '${updatedAt.toLocal().hour.toString().padLeft(2, '0')}:${updatedAt.toLocal().minute.toString().padLeft(2, '0')}';

    return OrderRecord(
      id: row['id'] as String,
      businessId: row['business_id'] as String,
      code: row['code'] as String,
      customerName: (row['customer_name'] as String?)?.isNotEmpty == true
          ? row['customer_name'] as String
          : 'Cliente',
      customerPhone: row['customer_phone'] as String?,
      fulfillmentType: row['fulfillment_type'] == 'delivery'
          ? 'Delivery'
          : 'Recojo en tienda',
      deliveryAddress: row['delivery_address'] as String?,
      notes: (row['notes'] as String?) ?? '',
      state: OrderState.fromWireValue((row['state'] as String?) ?? 'draft'),
      items: [
        for (final item in itemsRaw.cast<Map<String, dynamic>>())
          OrderItem(
            productId: (item['product_id'] as String?) ?? '',
            nameSnapshot: item['name_snapshot'] as String,
            unitPriceMinor: (item['unit_price_minor'] as num).toInt(),
            quantity: (item['quantity'] as num).toInt(),
          ),
      ],
      payment: PaymentSummary(
        providerLabel: (latestPayment?['provider'] as String?) == 'culqi'
            ? 'Culqi'
            : ((latestPayment?['provider'] as String?) ?? 'Cobro'),
        reference:
            (latestPayment?['external_reference'] as String?) ??
            'PAY-${row['code']}',
        amountMinor:
            (latestPayment?['amount_minor'] as num?)?.toInt() ??
            (row['total_minor'] as num).toInt(),
        state: _parsePaymentState(latestPayment?['state'] as String?),
        reconciliationNote: latestPayment?['reconciliation_reason'] as String?,
      ),
      updatedAtLabel: timeLabel,
    );
  }

  @override
  Future<Result<List<OrderRecord>>> fetchOrders(String businessId) async {
    if (businessId.isEmpty) return const Success([]);
    try {
      final rows = await _client
          .from('orders')
          .select(
            'id, business_id, code, state, fulfillment_type, customer_name, customer_phone, '
            'delivery_address, notes, total_minor, updated_at, '
            'order_items(product_id, name_snapshot, unit_price_minor, quantity), '
            'payment_attempts(provider, external_reference, amount_minor, state, reconciliation_reason)',
          )
          .eq('business_id', businessId)
          .order('created_at', ascending: false)
          .limit(100);

      return Success([for (final row in rows) _mapRow(row)]);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudieron cargar los pedidos.'),
      );
    }
  }

  @override
  Future<Result<OrderRecord>> createOrderRemote({
    required String businessId,
    required String customerName,
    required String fulfillmentType,
    required List<OrderItem> items,
    String? customerPhone,
    String? deliveryAddress,
    String notes = '',
  }) async {
    try {
      final orderId = await _client.rpc<String>(
        'create_order_with_items',
        params: {
          'p_business_id': businessId,
          'p_customer_name': customerName.trim(),
          'p_fulfillment_type': fulfillmentType,
          'p_items': [
            for (final item in items)
              {'product_id': item.productId, 'quantity': item.quantity},
          ],
          'p_customer_phone': customerPhone,
          'p_delivery_address': deliveryAddress,
          'p_notes': notes,
        },
      );
      final refreshed = await fetchOrders(businessId);
      return refreshed.fold(
        onSuccess: (list) {
          final created = list.where((o) => o.id == orderId).firstOrNull;
          if (created == null) {
            return const Failure(
              NotFoundAppError('Pedido creado no encontrado.'),
            );
          }
          return Success(created);
        },
        onFailure: Failure.new,
      );
    } on PostgrestException catch (e) {
      if (e.message.contains('plan_limit_reached')) {
        return const Failure(
          PlanLimitAppError(
            'Alcanzaste el límite mensual de pedidos de tu plan.',
          ),
        );
      }
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('No se pudo registrar el pedido.'));
    }
  }

  @override
  Future<Result<OrderRecord>> transitionOrderRemote({
    required String businessId,
    required String orderId,
    required OrderState nextState,
    String? reason,
  }) async {
    try {
      await _client.rpc<Map<String, dynamic>>(
        'transition_order_state',
        params: {
          'p_order_id': orderId,
          'p_next_state': nextState.wireValue,
          'p_reason': reason,
        },
      );
      final refreshed = await fetchOrders(businessId);
      return refreshed.fold(
        onSuccess: (list) {
          final updated = list.where((o) => o.id == orderId).firstOrNull;
          if (updated == null) {
            return const Failure(NotFoundAppError('Pedido no encontrado.'));
          }
          return Success(updated);
        },
        onFailure: Failure.new,
      );
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo actualizar el estado del pedido.'),
      );
    }
  }

  @override
  Future<Result<OrderRecord>> reconcileManuallyRemote({
    required String orderId,
    required String reason,
  }) async {
    try {
      final row = await _client.rpc<Map<String, dynamic>>(
        'reconcile_payment_manually',
        params: {'p_order_id': orderId, 'p_reason': reason.trim()},
      );
      final businessId = row['business_id'] as String;
      final refreshed = await fetchOrders(businessId);
      return refreshed.fold(
        onSuccess: (list) {
          final updated = list.where((o) => o.id == orderId).firstOrNull;
          if (updated == null) {
            return const Failure(NotFoundAppError('Pedido no encontrado.'));
          }
          return Success(updated);
        },
        onFailure: Failure.new,
      );
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo registrar la conciliación manual.'),
      );
    }
  }
}
