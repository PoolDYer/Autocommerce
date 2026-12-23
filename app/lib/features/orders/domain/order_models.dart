import '../../../core/domain/money.dart';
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
  });

  final String id;
  final String businessId;
  final String code;
  final String customerName;
  final String fulfillmentType;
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
      fulfillmentType: fulfillmentType,
      state: state ?? this.state,
      items: items,
      payment: payment ?? this.payment,
      updatedAtLabel: updatedAtLabel ?? this.updatedAtLabel,
    );
  }
}

/// Puerto de pedidos (DIP — sustituible por SupabaseOrderRepository en Fase 3).
abstract interface class OrderRepository {
  List<OrderRecord> loadOrders();
}
