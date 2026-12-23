import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import 'order_models.dart';

/// Máquina de estados de pedidos (State Machine Pattern).
///
/// Valida estrictamente las transiciones definidas en la Sección 11.4 y `docs/API.md`.
abstract final class OrderStateMachine {
  static Result<OrderRecord> transition({
    required OrderRecord order,
    required OrderState nextState,
    String updatedAtLabel = 'Ahora',
  }) {
    if (!order.state.allowedNextStates.contains(nextState)) {
      return Failure(
        InvalidStateTransitionError(
          'Transición inválida de "${order.state.displayLabel}" a "${nextState.displayLabel}".',
        ),
      );
    }

    return Success(
      order.copyWith(state: nextState, updatedAtLabel: updatedAtLabel),
    );
  }
}
