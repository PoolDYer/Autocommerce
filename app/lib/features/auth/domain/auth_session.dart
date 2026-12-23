enum UserRole {
  owner,
  operator;

  String get displayLabel => switch (this) {
    UserRole.owner => 'Propietario',
    UserRole.operator => 'Operador',
  };
}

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

  bool get canManageBillingAndSecrets => role == UserRole.owner;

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

abstract interface class AuthRepository {
  DemoSession createDemoSession({UserRole role = UserRole.owner});
}
