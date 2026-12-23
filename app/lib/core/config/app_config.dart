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

/// Configuración pública de la aplicación.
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
  });

  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'local');
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

    return AppConfig(
      environment: AppEnvironment.fromName(rawEnv),
      supabaseUrl: supabaseUrl,
      supabaseAnonKey: supabaseAnonKey,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String currencyCode;
  final String timezone;
  final String defaultLocale;

  /// En Fase 1 y entorno local se opera únicamente con repositorios Fake y datos ficticios.
  bool get isDemoMode => environment == AppEnvironment.local;

  bool get hasPublicBackendConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
