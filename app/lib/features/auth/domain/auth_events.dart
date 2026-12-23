import '../../../core/domain/domain_event.dart';
import '../../../core/domain/role_authorization_policy.dart';

final class RoleSwitchedEvent extends DomainEvent {
  const RoleSwitchedEvent({
    required super.occurredAtUtc,
    required super.businessId,
    required this.newRole,
  });

  final UserRole newRole;
}

final class BusinessNameUpdatedEvent extends DomainEvent {
  const BusinessNameUpdatedEvent({
    required super.occurredAtUtc,
    required super.businessId,
    required this.newName,
  });

  final String newName;
}
