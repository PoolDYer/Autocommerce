import '../../../core/domain/result.dart';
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
    String? displayName,
    String? businessId,
    String? businessName,
    UserRole? role,
    bool? onboardingCompleted,
  }) {
    return DemoSession(
      userId: userId,
      displayName: displayName ?? this.displayName,
      email: email,
      businessId: businessId ?? this.businessId,
      businessName: businessName ?? this.businessName,
      role: role ?? this.role,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

/// Puerto de autenticación y sesión (DIP — Fake en local, Supabase Auth en staging/prod).
abstract interface class AuthRepository {
  bool get isSimulated;

  DemoSession createDemoSession({UserRole role = UserRole.owner});

  Future<DemoSession?> restoreSession();

  Future<Result<DemoSession>> signInWithPassword({
    required String email,
    required String password,
  });

  Future<Result<DemoSession>> signUpWithPassword({
    required String email,
    required String password,
    required String displayName,
  });

  Future<Result<void>> sendPasswordResetEmail(String email);

  Future<Result<DemoSession>> createBusinessOnboarding({
    required String businessName,
    required String businessType,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
  });

  Future<Result<void>> updateBusinessNameRemote({
    required String businessId,
    required String businessName,
  });

  Future<Result<void>> signOutRemote();

  Future<Result<void>> requestAccountDeletion({
    required String confirmation,
    required String reason,
  });
}
