import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import 'payment_models.dart';

/// Máquina de estados de cobros independiente del estado del pedido (Sección 11.4).
abstract final class PaymentStateMachine {
  static Result<PaymentSummary> reconcileManually({
    required PaymentSummary current,
    required String reason,
  }) {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      return const Failure(
        ValidationAppError(
          'Debes registrar un motivo para la conciliación manual.',
        ),
      );
    }

    if (!current.state.allowedNextStates.contains(
      PaymentState.reconciledManually,
    )) {
      return Failure(
        InvalidStateTransitionError(
          'No se puede conciliar manualmente un pago en estado "${current.state.displayLabel}".',
        ),
      );
    }

    return Success(
      current.copyWith(
        state: PaymentState.reconciledManually,
        reconciliationNote: trimmedReason,
      ),
    );
  }
}
