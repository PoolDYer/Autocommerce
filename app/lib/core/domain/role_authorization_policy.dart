/// Roles de negocio soportados por el modelo multiempresa (Sección 7.3).
enum UserRole {
  owner,
  operator;

  String get displayLabel => switch (this) {
    UserRole.owner => 'Propietario',
    UserRole.operator => 'Operador',
  };
}

/// Política centralizada de autorización por rol (RBAC Policy Pattern).
///
/// Complementa (nunca reemplaza) las políticas RLS y validaciones del backend.
abstract final class RoleAuthorizationPolicy {
  static bool canManageBilling(UserRole role) => role == UserRole.owner;

  static bool canManageIntegrations(UserRole role) => role == UserRole.owner;

  static bool canManageMembers(UserRole role) => role == UserRole.owner;

  static bool canConfigureBusiness(UserRole role) => role == UserRole.owner;

  static bool canManageCatalog(UserRole role) => true;

  static bool canHandleConversations(UserRole role) => true;

  static bool canReconcilePaymentManually(UserRole role) => true;
}
