import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/payment_gateway.dart';
import '../domain/payment_models.dart';

/// Adaptador real de cobros vía Edge Functions (`create-payment` y `payment-status`).
final class SupabasePaymentGateway implements PaymentGateway {
  const SupabasePaymentGateway({this.isSandbox = false});

  final bool isSandbox;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  String get providerName => isSandbox ? 'Culqi Sandbox' : 'Culqi';

  @override
  bool get isSandboxOrDemo => isSandbox;

  @override
  Result<PaymentSummary> createPaymentAttempt({
    required String businessId,
    required String orderId,
    required Money amount,
    required String idempotencyKey,
  }) {
    return Success(
      PaymentSummary(
        providerLabel: providerName,
        reference: 'PAY-$orderId',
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
    try {
      final resp = await _client.functions.invoke(
        'create-payment',
        body: {'business_id': businessId, 'order_id': orderId},
      );
      if (resp.status >= 400) {
        return const Failure(
          ValidationAppError(
            'El comercio aún no tiene configurada su pasarela de pagos en el servidor.',
          ),
        );
      }
      final data = resp.data as Map<String, dynamic>;
      return Success(
        PaymentSummary(
          providerLabel: providerName,
          reference: (data['external_reference'] as String?) ?? 'PAY-$orderId',
          amountMinor:
              (data['amount_minor'] as num?)?.toInt() ?? amount.minorUnits,
          state: PaymentState.pending,
        ),
      );
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo generar el intento de pago con Culqi.'),
      );
    }
  }

  @override
  Future<Result<PaymentState>> checkRemotePaymentStatus({
    required String businessId,
    required String orderId,
  }) async {
    try {
      final resp = await _client.functions.invoke(
        'payment-status',
        body: {'business_id': businessId, 'order_id': orderId},
      );
      if (resp.status >= 400) {
        return const Failure(
          ValidationAppError('No se pudo consultar el estado del pago.'),
        );
      }
      final data = resp.data as Map<String, dynamic>;
      final status = data['status'] as String?;
      return Success(switch (status) {
        'verified' => PaymentState.verified,
        'reconciled_manually' => PaymentState.reconciledManually,
        'manual_review' => PaymentState.manualReview,
        'expired' => PaymentState.expired,
        'failed' => PaymentState.failed,
        _ => PaymentState.pending,
      });
    } on Exception {
      return const Failure(
        NetworkAppError('Error de red al verificar el cobro en el proveedor.'),
      );
    }
  }
}
