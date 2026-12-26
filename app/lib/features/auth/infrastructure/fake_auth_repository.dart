import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/auth_session.dart';

/// Adaptador Fake en memoria para entorno local DEMO y pruebas automatizadas.
final class FakeAuthRepository implements AuthRepository {
  const FakeAuthRepository();

  @override
  bool get isSimulated => true;

  @override
  DemoSession createDemoSession({UserRole role = UserRole.owner}) {
    return DemoSession(
      userId: role == UserRole.owner ? 'demo-owner-01' : 'demo-operator-01',
      displayName: role == UserRole.owner
          ? 'María Quispe (DEMO)'
          : 'Carlos Mendoza (DEMO)',
      email: role == UserRole.owner
          ? 'propietario@saborhuamanga.demo'
          : 'operador@saborhuamanga.demo',
      businessId: 'biz-ayacucho-demo-01',
      businessName: 'Sabor Huamanga (DEMO)',
      role: role,
      onboardingCompleted: true,
    );
  }

  @override
  Future<DemoSession?> restoreSession() async => createDemoSession();

  @override
  Future<Result<DemoSession>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa correo y contraseña válidos.'),
      );
    }
    return Success(createDemoSession());
  }

  @override
  Future<Result<DemoSession>> signUpWithPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (email.trim().isEmpty || password.length < 6) {
      return const Failure(
        ValidationAppError(
          'Ingresa un correo válido y una contraseña de al menos 6 caracteres.',
        ),
      );
    }
    return Success(
      createDemoSession().copyWith(
        displayName: displayName.trim().isEmpty
            ? 'Propietario (DEMO)'
            : displayName.trim(),
        onboardingCompleted: false,
      ),
    );
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    return const Success(null);
  }

  @override
  Future<Result<DemoSession>> createBusinessOnboarding({
    required String businessName,
    required String businessType,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
  }) async {
    final trimmed = businessName.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el nombre de tu negocio.'),
      );
    }
    return Success(
      createDemoSession().copyWith(
        businessName: trimmed,
        onboardingCompleted: true,
      ),
    );
  }

  @override
  Future<Result<void>> updateBusinessNameRemote({
    required String businessId,
    required String businessName,
  }) async {
    return const Success(null);
  }

  @override
  Future<Result<void>> signOutRemote() async => const Success(null);

  @override
  Future<Result<void>> requestAccountDeletion({
    required String confirmation,
    required String reason,
  }) async {
    if (confirmation.trim().toUpperCase() != 'ELIMINAR') {
      return const Failure(
        ValidationAppError('Escribe ELIMINAR para confirmar la eliminación.'),
      );
    }
    return const Success(null);
  }
}
