/// Errores de aplicación seguros para mostrar al usuario (sin secretos ni stack traces).
sealed class AppError implements Exception {
  const AppError(this.userMessage, {this.code});

  final String userMessage;
  final String? code;

  @override
  String toString() => 'AppError(code: $code, message: $userMessage)';
}

final class NetworkAppError extends AppError {
  const NetworkAppError([
    super.userMessage =
        'Sin conexión a internet. Verifica tu señal e intenta nuevamente.',
  ]) : super(code: 'network_unavailable');
}

final class SessionExpiredAppError extends AppError {
  const SessionExpiredAppError([
    super.userMessage =
        'Tu sesión expiró. Vuelve a iniciar sesión para continuar.',
  ]) : super(code: 'session_expired');
}

final class PlanLimitAppError extends AppError {
  const PlanLimitAppError([
    super.userMessage =
        'Alcanzaste el límite mensual de tu plan actual. Puedes seguir atendiendo manualmente o revisar tu plan.',
  ]) : super(code: 'plan_limit_reached');
}

final class ValidationAppError extends AppError {
  const ValidationAppError(super.userMessage) : super(code: 'validation_error');
}

final class UnexpectedAppError extends AppError {
  const UnexpectedAppError([
    super.userMessage =
        'Ocurrió un inconveniente inesperado. Intenta de nuevo en unos momentos.',
  ]) : super(code: 'unexpected_error');
}
