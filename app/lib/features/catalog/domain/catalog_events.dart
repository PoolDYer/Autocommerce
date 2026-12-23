import '../../../core/domain/domain_event.dart';

final class CatalogProductAddedEvent extends DomainEvent {
  const CatalogProductAddedEvent({
    required super.occurredAtUtc,
    required super.businessId,
    required this.productId,
    required this.priceMinor,
  });

  final String productId;
  final int priceMinor;
}

final class CatalogProductAvailabilityChangedEvent extends DomainEvent {
  const CatalogProductAvailabilityChangedEvent({
    required super.occurredAtUtc,
    required super.businessId,
    required this.productId,
    required this.available,
  });

  final String productId;
  final bool available;
}
