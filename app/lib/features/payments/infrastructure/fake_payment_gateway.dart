import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/payment_gateway.dart';
import '../domain/payment_models.dart';

/// Adaptador simulado de cobros para desarrollo local y tests (sin dinero real).
final class FakePaymentGateway implements PaymentGateway {
  const FakePaymentGateway();

  @override
  String get providerName => 'Culqi Sandbox (simulado)';

  @override
  bool get isSandboxOrDemo => true;

  @override
  Result<PaymentSummary> createPaymentAttempt({
    required String businessId,
    required String orderId,
    required Money amount,
    required String idempotencyKey,
  }) {
    if (amount.minorUnits <= 0) {
      return const Failure(
        ValidationAppError('El monto del cobro debe ser mayor a cero.'),
      );
    }
    return Success(
      PaymentSummary(
        providerLabel: providerName,
        reference: 'DEMO-$orderId',
        amountMinor: amount.minorUnits,
        state: PaymentState.pending,
      ),
    );
  }

  @override
  Future<Result<PaymentSummary>> createRemotePaymentOrder({
    required String businessId,
    required String orderId,
    required Money amount,
  }) async {
    return createPaymentAttempt(
      businessId: businessId,
      orderId: orderId,
      amount: amount,
      idempotencyKey: 'demo-$orderId',
    );
  }

  @override
  Future<Result<PaymentState>> checkRemotePaymentStatus({
    required String businessId,
    required String orderId,
  }) async {
    return const Success(PaymentState.pending);
  }
}
