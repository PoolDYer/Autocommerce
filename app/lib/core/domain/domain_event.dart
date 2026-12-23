import 'dart:async';

/// Evento de dominio inmutable para desacoplar módulos (Observer Pattern).
///
/// Permite suscribir auditoría, métricas o notificaciones en fases futuras
/// sin modificar los casos de uso emisores (Open/Closed Principle).
abstract base class DomainEvent {
  const DomainEvent({required this.occurredAtUtc, required this.businessId});

  final DateTime occurredAtUtc;
  final String businessId;
}

/// Bus de eventos en memoria para comunicación desacoplada dentro del monolito modular.
abstract interface class DomainEventBus {
  Stream<DomainEvent> get stream;
  void publish(DomainEvent event);
  void dispose();
}

final class InMemoryDomainEventBus implements DomainEventBus {
  final StreamController<DomainEvent> _controller =
      StreamController<DomainEvent>.broadcast();

  @override
  Stream<DomainEvent> get stream => _controller.stream;

  @override
  void publish(DomainEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  @override
  void dispose() {
    _controller.close();
  }
}
