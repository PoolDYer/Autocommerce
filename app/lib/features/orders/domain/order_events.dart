import '../../../core/domain/domain_event.dart';
import 'order_models.dart';

final class OrderTransitionedEvent extends DomainEvent {
  const OrderTransitionedEvent({
    required super.occurredAtUtc,
    required super.businessId,
    required this.orderId,
    required this.previousState,
    required this.nextState,
  });

  final String orderId;
  final OrderState previousState;
  final OrderState nextState;
}

final class PaymentManuallyReconciledEvent extends DomainEvent {
  const PaymentManuallyReconciledEvent({
    required super.occurredAtUtc,
    required super.businessId,
    required this.orderId,
    required this.reason,
  });

  final String orderId;
  final String reason;
}
