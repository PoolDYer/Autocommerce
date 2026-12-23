import '../errors/app_error.dart';
import 'result.dart';

/// Estados de un job duradero de outbox (Sección 13 / Fase 7).
enum OutboxJobState { pending, processing, completed, failed, deadLetter }

class OutboxJob {
  const OutboxJob({
    required this.id,
    required this.businessId,
    required this.type,
    required this.idempotencyKey,
    required this.attempts,
    required this.maxAttempts,
    required this.state,
    this.lastError,
  });

  final String id;
  final String businessId;
  final String type;
  final String idempotencyKey;
  final int attempts;
  final int maxAttempts;
  final OutboxJobState state;
  final String? lastError;

  OutboxJob copyWith({
    int? attempts,
    OutboxJobState? state,
    String? lastError,
  }) {
    return OutboxJob(
      id: id,
      businessId: businessId,
      type: type,
      idempotencyKey: idempotencyKey,
      attempts: attempts ?? this.attempts,
      maxAttempts: maxAttempts,
      state: state ?? this.state,
      lastError: lastError ?? this.lastError,
    );
  }
}

/// Motor en memoria de Outbox idempotente con reintentos acotados y dead-letter (Fase 4/7).
final class InMemoryOutboxProcessor {
  final List<OutboxJob> _jobs = [];

  List<OutboxJob> get jobs => List.unmodifiable(_jobs);

  /// Encola de forma idempotente: repetir `idempotencyKey` NO crea duplicados.
  Result<OutboxJob> enqueue({
    required String businessId,
    required String type,
    required String idempotencyKey,
    int maxAttempts = 3,
  }) {
    final existing = _jobs.where((j) => j.idempotencyKey == idempotencyKey);
    if (existing.isNotEmpty) {
      return Success(existing.first);
    }

    final job = OutboxJob(
      id: 'job-${_jobs.length + 1}',
      businessId: businessId,
      type: type,
      idempotencyKey: idempotencyKey,
      attempts: 0,
      maxAttempts: maxAttempts,
      state: OutboxJobState.pending,
    );
    _jobs.add(job);
    return Success(job);
  }

  /// Reclama el siguiente job pendiente y ejecuta [handler], aplicando reintentos o `deadLetter`.
  Result<OutboxJob> processNext(bool Function(OutboxJob job) handler) {
    final index = _jobs.indexWhere(
      (j) =>
          (j.state == OutboxJobState.pending ||
              j.state == OutboxJobState.failed) &&
          j.attempts < j.maxAttempts,
    );
    if (index == -1) {
      return const Failure(NotFoundAppError('No hay jobs pendientes.'));
    }

    final claimed = _jobs[index].copyWith(
      attempts: _jobs[index].attempts + 1,
      state: OutboxJobState.processing,
    );
    _jobs[index] = claimed;

    final ok = handler(claimed);
    if (ok) {
      final done = claimed.copyWith(state: OutboxJobState.completed);
      _jobs[index] = done;
      return Success(done);
    }

    final nextState = claimed.attempts >= claimed.maxAttempts
        ? OutboxJobState.deadLetter
        : OutboxJobState.failed;
    final failed = claimed.copyWith(
      state: nextState,
      lastError: 'Handler returned failure on attempt ${claimed.attempts}',
    );
    _jobs[index] = failed;
    return Failure(UnexpectedAppError(failed.lastError!));
  }
}
