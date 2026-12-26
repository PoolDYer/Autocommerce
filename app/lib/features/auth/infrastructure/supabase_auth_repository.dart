import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/auth_session.dart';

/// Adaptador real de autenticación y onboarding contra Supabase Auth + PostgreSQL RLS.
final class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  bool get isSimulated => false;

  @override
  DemoSession createDemoSession({UserRole role = UserRole.owner}) {
    throw UnsupportedError('Demo session no disponible en entorno remoto.');
  }

  Future<DemoSession?> _buildSessionForUser(User user) async {
    final profile = await _client
        .from('profiles')
        .select('display_name')
        .eq('id', user.id)
        .maybeSingle();

    final membership = await _client
        .from('business_members')
        .select('business_id, role, businesses(name, settings)')
        .eq('user_id', user.id)
        .eq('status', 'active')
        .limit(1)
        .maybeSingle();

    final displayName =
        (profile?['display_name'] as String?) ??
        (user.userMetadata?['display_name'] as String?) ??
        (user.email?.split('@').first ?? 'Usuario');

    if (membership == null) {
      return DemoSession(
        userId: user.id,
        displayName: displayName,
        email: user.email ?? '',
        businessId: '',
        businessName: 'Configura tu negocio',
        role: UserRole.owner,
        onboardingCompleted: false,
      );
    }

    final biz = membership['businesses'] as Map<String, dynamic>?;
    final roleRaw = membership['role'] as String? ?? 'operator';
    return DemoSession(
      userId: user.id,
      displayName: displayName,
      email: user.email ?? '',
      businessId: membership['business_id'] as String,
      businessName: (biz?['name'] as String?) ?? 'Mi negocio',
      role: roleRaw == 'owner' ? UserRole.owner : UserRole.operator,
      onboardingCompleted: true,
    );
  }

  @override
  Future<DemoSession?> restoreSession() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;
      return await _buildSessionForUser(user);
    } on Exception {
      return null;
    }
  }

  @override
  Future<Result<DemoSession>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return const Failure(
          ValidationAppError('No se pudo iniciar sesión. Verifica tus datos.'),
        );
      }
      final session = await _buildSessionForUser(user);
      if (session == null) {
        return const Failure(SessionExpiredAppError());
      }
      return Success(session);
    } on AuthException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError(
          'No se pudo conectar con el servidor de autenticación.',
        ),
      );
    }
  }

  @override
  Future<Result<DemoSession>> signUpWithPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim()},
      );
      final user = response.user;
      if (user == null) {
        return const Failure(
          ValidationAppError('No se pudo registrar la cuenta.'),
        );
      }
      if (response.session == null) {
        return const Failure(
          ValidationAppError(
            'Cuenta creada. Revisa tu correo electrónico para confirmarla antes de ingresar.',
          ),
        );
      }
      final session = await _buildSessionForUser(user);
      return Success(
        session ??
            DemoSession(
              userId: user.id,
              displayName: displayName.trim(),
              email: email.trim(),
              businessId: '',
              businessName: 'Configura tu negocio',
              role: UserRole.owner,
              onboardingCompleted: false,
            ),
      );
    } on AuthException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('Error de red al crear la cuenta.'));
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: 'inbly://auth-callback',
      );
      return const Success(null);
    } on AuthException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo enviar el correo de recuperación.'),
      );
    }
  }

  @override
  Future<Result<DemoSession>> createBusinessOnboarding({
    required String businessName,
    required String businessType,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        return const Failure(SessionExpiredAppError());
      }
      await _client.rpc<String>(
        'create_business_with_owner',
        params: {
          'p_name': businessName.trim(),
          'p_business_type': businessType,
          'p_address': address.trim(),
          'p_supports_pickup': supportsPickup,
          'p_supports_delivery': supportsDelivery,
          'p_display_name': user.userMetadata?['display_name'],
        },
      );
      final session = await _buildSessionForUser(user);
      if (session == null) {
        return const Failure(SessionExpiredAppError());
      }
      return Success(session);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo crear tu negocio en el servidor.'),
      );
    }
  }

  @override
  Future<Result<void>> updateBusinessNameRemote({
    required String businessId,
    required String businessName,
  }) async {
    try {
      await _client
          .from('businesses')
          .update({'name': businessName.trim()})
          .eq('id', businessId);
      return const Success(null);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo actualizar el nombre del negocio.'),
      );
    }
  }

  @override
  Future<Result<void>> signOutRemote() async {
    try {
      await _client.auth.signOut();
      return const Success(null);
    } on Exception {
      return const Failure(NetworkAppError('No se pudo cerrar sesión.'));
    }
  }

  @override
  Future<Result<void>> requestAccountDeletion({
    required String confirmation,
    required String reason,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'account-deletion',
        body: {'confirmation': confirmation, 'reason': reason},
      );
      if (response.status >= 400) {
        return const Failure(
          ValidationAppError('No se pudo completar la eliminación de cuenta.'),
        );
      }
      await _client.auth.signOut();
      return const Success(null);
    } on Exception {
      return const Failure(
        NetworkAppError('Error de red al solicitar eliminación de cuenta.'),
      );
    }
  }
}
