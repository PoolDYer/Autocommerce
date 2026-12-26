import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../payments/domain/payment_models.dart';

/// Estados permitidos del pedido (Sección 11.4).
enum OrderState {
  draft,
  confirmed,
  awaitingPayment,
  paid,
  preparing,
  ready,
  fulfilled,
  canceled;

  String get displayLabel => switch (this) {
    OrderState.draft => 'Borrador',
    OrderState.confirmed => 'Confirmado',
    OrderState.awaitingPayment => 'Esperando pago',
    OrderState.paid => 'Pagado',
    OrderState.preparing => 'En preparación',
    OrderState.ready => 'Listo',
    OrderState.fulfilled => 'Entregado',
    OrderState.canceled => 'Cancelado',
  };

  String get wireValue => switch (this) {
    OrderState.draft => 'draft',
    OrderState.confirmed => 'confirmed',
    OrderState.awaitingPayment => 'awaiting_payment',
    OrderState.paid => 'paid',
    OrderState.preparing => 'preparing',
    OrderState.ready => 'ready',
    OrderState.fulfilled => 'fulfilled',
    OrderState.canceled => 'canceled',
  };

  static OrderState fromWireValue(String raw) => switch (raw) {
    'draft' => OrderState.draft,
    'confirmed' => OrderState.confirmed,
    'awaiting_payment' => OrderState.awaitingPayment,
    'paid' => OrderState.paid,
    'preparing' => OrderState.preparing,
    'ready' => OrderState.ready,
    'fulfilled' => OrderState.fulfilled,
    'canceled' => OrderState.canceled,
    _ => OrderState.draft,
  };

  List<OrderState> get allowedNextStates => switch (this) {
    OrderState.draft => const [OrderState.confirmed, OrderState.canceled],
    OrderState.confirmed => const [
      OrderState.awaitingPayment,
      OrderState.preparing,
      OrderState.canceled,
    ],
    OrderState.awaitingPayment => const [OrderState.paid, OrderState.canceled],
    OrderState.paid => const [OrderState.preparing, OrderState.canceled],
    OrderState.preparing => const [OrderState.ready, OrderState.canceled],
    OrderState.ready => const [OrderState.fulfilled],
    OrderState.fulfilled => const [],
    OrderState.canceled => const [],
  };
}

class OrderItem {
  const OrderItem({
    required this.productId,
    required this.nameSnapshot,
    required this.unitPriceMinor,
    required this.quantity,
  });

  final String productId;
  final String nameSnapshot;
  final int unitPriceMinor;
  final int quantity;

  Money get unitPrice => Money.pen(unitPriceMinor);

  Money get subtotal => unitPrice.multiplyByQuantity(quantity);

  int get subtotalMinor => subtotal.minorUnits;
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.code,
    required this.customerName,
    required this.fulfillmentType,
    required this.state,
    required this.items,
    required this.payment,
    required this.updatedAtLabel,
    this.businessId = 'biz-ayacucho-demo-01',
    this.customerPhone,
    this.deliveryAddress,
    this.notes = '',
  });

  final String id;
  final String businessId;
  final String code;
  final String customerName;
  final String? customerPhone;
  final String fulfillmentType;
  final String? deliveryAddress;
  final String notes;
  final OrderState state;
  final List<OrderItem> items;
  final PaymentSummary payment;
  final String updatedAtLabel;

  /// Total calculado únicamente sobre enteros en céntimos mediante [Money].
  Money get totalMoney =>
      items.fold<Money>(Money.zeroPen, (sum, i) => sum + i.subtotal);

  int get totalMinor => totalMoney.minorUnits;

  OrderRecord copyWith({
    OrderState? state,
    PaymentSummary? payment,
    String? updatedAtLabel,
  }) {
    return OrderRecord(
      id: id,
      businessId: businessId,
      code: code,
      customerName: customerName,
      customerPhone: customerPhone,
      fulfillmentType: fulfillmentType,
      deliveryAddress: deliveryAddress,
      notes: notes,
      state: state ?? this.state,
      items: items,
      payment: payment ?? this.payment,
      updatedAtLabel: updatedAtLabel ?? this.updatedAtLabel,
    );
  }
}

/// Puerto de pedidos (DIP — Fake en local, Supabase RPCs en staging/prod).
abstract interface class OrderRepository {
  List<OrderRecord> loadOrders();

  Future<Result<List<OrderRecord>>> fetchOrders(String businessId);

  Future<Result<OrderRecord>> createOrderRemote({
    required String businessId,
    required String customerName,
    required String fulfillmentType,
    required List<OrderItem> items,
    String? customerPhone,
    String? deliveryAddress,
    String notes = '',
  });

  Future<Result<OrderRecord>> transitionOrderRemote({
    required String businessId,
    required String orderId,
    required OrderState nextState,
    String? reason,
  });

  Future<Result<OrderRecord>> reconcileManuallyRemote({
    required String orderId,
    required String reason,
  });
}
