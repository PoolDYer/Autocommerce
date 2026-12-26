import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnvironment {
  local,
  staging,
  prod;

  static AppEnvironment fromName(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'staging':
        return AppEnvironment.staging;
      case 'prod':
      case 'production':
        return AppEnvironment.prod;
      case 'local':
      default:
        return AppEnvironment.local;
    }
  }

  String get displayLabel {
    switch (this) {
      case AppEnvironment.local:
        return 'DEMO LOCAL';
      case AppEnvironment.staging:
        return 'STAGING SANDBOX';
      case AppEnvironment.prod:
        return 'PRODUCCIÓN';
    }
  }
}

/// Configuración pública de la aplicación (inyectada vía `--dart-define`).
///
/// Nunca almacenar aquí claves privadas, `service_role` ni tokens de proveedores.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.currencyCode = 'PEN',
    this.timezone = 'America/Lima',
    this.defaultLocale = 'es-PE',
    this.privacyPolicyUrl = 'https://inbly.pe/privacidad',
    this.termsOfServiceUrl = 'https://inbly.pe/terminos',
    this.accountDeletionUrl = 'https://inbly.pe/eliminar-cuenta',
    this.supportEmail = 'soporte@inbly.pe',
    this.playSubscriptionProductId = 'pro_subscription',
  });

  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'local');
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const privacyUrl = String.fromEnvironment(
      'PRIVACY_POLICY_URL',
      defaultValue: 'https://inbly.pe/privacidad',
    );
    const termsUrl = String.fromEnvironment(
      'TERMS_URL',
      defaultValue: 'https://inbly.pe/terminos',
    );
    const deletionUrl = String.fromEnvironment(
      'ACCOUNT_DELETION_URL',
      defaultValue: 'https://inbly.pe/eliminar-cuenta',
    );
    const supportEmail = String.fromEnvironment(
      'SUPPORT_EMAIL',
      defaultValue: 'soporte@inbly.pe',
    );
    const playProductId = String.fromEnvironment(
      'PLAY_SUBSCRIPTION_PRODUCT_ID',
      defaultValue: 'pro_subscription',
    );

    return AppConfig(
      environment: AppEnvironment.fromName(rawEnv),
      supabaseUrl: supabaseUrl,
      supabaseAnonKey: supabaseAnonKey,
      privacyPolicyUrl: privacyUrl,
      termsOfServiceUrl: termsUrl,
      accountDeletionUrl: deletionUrl,
      supportEmail: supportEmail,
      playSubscriptionProductId: playProductId,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String currencyCode;
  final String timezone;
  final String defaultLocale;
  final String privacyPolicyUrl;
  final String termsOfServiceUrl;
  final String accountDeletionUrl;
  final String supportEmail;
  final String playSubscriptionProductId;

  /// En entorno local se opera con repositorios Fake y datos ficticios DEMO.
  bool get isDemoMode => environment == AppEnvironment.local;

  bool get hasPublicBackendConfig =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.contains('placeholder');

  bool get usesRemoteBackend => !isDemoMode && hasPublicBackendConfig;
}

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
