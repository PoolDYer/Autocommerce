import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import 'payment_models.dart';

/// Puerto del proveedor de cobros de clientes (Sección 11 — Fake / Culqi).
abstract interface class PaymentGateway {
  String get providerName;
  bool get isSandboxOrDemo;

  Result<PaymentSummary> createPaymentAttempt({
    required String businessId,
    required String orderId,
    required Money amount,
    required String idempotencyKey,
  });

  Future<Result<PaymentSummary>> createRemotePaymentOrder({
    required String businessId,
    required String orderId,
    required Money amount,
  });

  Future<Result<PaymentState>> checkRemotePaymentStatus({
    required String businessId,
    required String orderId,
  });
}
