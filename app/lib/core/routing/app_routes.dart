abstract final class AppRoutes {
  static const String auth = '/auth';
  static const String onboarding = '/onboarding';

  // Cinco destinos principales de la barra inferior (Sección 8.1)
  static const String dashboard = '/inicio';
  static const String conversations = '/conversaciones';
  static const String orders = '/pedidos';
  static const String catalog = '/catalogo';
  static const String business = '/negocio';

  // Subpantallas
  static String conversationDetail(String id) => '/conversaciones/$id';
  static String orderDetail(String id) => '/pedidos/$id';
  static const String businessConfig = '/negocio/configuracion';
  static const String integrations = '/negocio/integraciones';
  static const String automation = '/negocio/automatizacion';
  static const String billing = '/negocio/planes';
  static const String accountSecurity = '/negocio/cuenta';
  static const String reports = '/negocio/reportes';
  static const String help = '/negocio/ayuda';
}
