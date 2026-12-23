import '../../../core/domain/role_authorization_policy.dart';

export '../../../core/domain/role_authorization_policy.dart' show UserRole;

class DemoSession {
  const DemoSession({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.businessId,
    required this.businessName,
    required this.role,
    required this.onboardingCompleted,
  });

  final String userId;
  final String displayName;
  final String email;
  final String businessId;
  final String businessName;
  final UserRole role;
  final bool onboardingCompleted;

  bool get canManageBillingAndSecrets =>
      RoleAuthorizationPolicy.canManageBilling(role) &&
      RoleAuthorizationPolicy.canManageIntegrations(role);

  DemoSession copyWith({
    String? businessName,
    UserRole? role,
    bool? onboardingCompleted,
  }) {
    return DemoSession(
      userId: userId,
      displayName: displayName,
      email: email,
      businessId: businessId,
      businessName: businessName ?? this.businessName,
      role: role ?? this.role,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

/// Puerto de autenticación y sesión (DIP — sustituible por SupabaseAuthRepository en Fase 2).
abstract interface class AuthRepository {
  DemoSession createDemoSession({UserRole role = UserRole.owner});
}
