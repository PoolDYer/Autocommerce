import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/domain/domain_event.dart';
import '../../features/auth/domain/auth_session.dart';
import '../../features/auth/infrastructure/fake_auth_repository.dart';
import '../../features/auth/infrastructure/supabase_auth_repository.dart';
import '../../features/automation/domain/automation_models.dart';
import '../../features/automation/infrastructure/fake_automation_repository.dart';
import '../../features/automation/infrastructure/supabase_automation_repository.dart';
import '../../features/billing/domain/billing_models.dart';
import '../../features/billing/infrastructure/fake_billing_gateway.dart';
import '../../features/billing/infrastructure/google_play_billing_gateway.dart';
import '../../features/catalog/domain/catalog_models.dart';
import '../../features/catalog/infrastructure/fake_catalog_repository.dart';
import '../../features/catalog/infrastructure/supabase_catalog_repository.dart';
import '../../features/conversations/domain/channel_gateway.dart';
import '../../features/conversations/domain/conversation_models.dart';
import '../../features/conversations/infrastructure/fake_conversation_repository.dart';
import '../../features/conversations/infrastructure/supabase_conversation_repository.dart';
import '../../features/integrations/domain/integration_models.dart';
import '../../features/integrations/infrastructure/fake_integrations_repository.dart';
import '../../features/integrations/infrastructure/supabase_integrations_repository.dart';
import '../../features/orders/domain/order_models.dart';
import '../../features/orders/infrastructure/fake_order_repository.dart';
import '../../features/orders/infrastructure/supabase_order_repository.dart';
import '../../features/payments/domain/payment_gateway.dart';
import '../../features/payments/infrastructure/fake_payment_gateway.dart';
import '../../features/payments/infrastructure/supabase_payment_gateway.dart';
import '../../features/settings/domain/business_settings_models.dart';
import '../../features/settings/infrastructure/fake_business_settings_repository.dart';
import '../../features/settings/infrastructure/supabase_business_settings_repository.dart';

/// Contrato de fábrica abstracta de adaptadores por entorno (Abstract Factory Pattern).
///
/// - En `local` provee `FakeModuleFactory` (datos DEMO en memoria, sin red).
/// - En `staging` / `prod` provee `SupabaseModuleFactory` (Supabase Auth, PostgreSQL RLS,
///   Storage, Edge Functions, WhatsApp Cloud API, Culqi y Google Play Billing).
abstract interface class AppModuleFactory {
  AuthRepository createAuthRepository();
  CatalogRepository createCatalogRepository();
  OrderRepository createOrderRepository();
  ConversationRepository createConversationRepository();
  ChannelGateway createChannelGateway();
  PaymentGateway createPaymentGateway();
  AutomationRepository createAutomationRepository();
  AiAssistantGateway createAiAssistantGateway();
  BillingGateway createBillingGateway();
  IntegrationsRepository createIntegrationsRepository();
  BusinessSettingsRepository createBusinessSettingsRepository();
}

final class FakeModuleFactory implements AppModuleFactory {
  const FakeModuleFactory();

  @override
  AuthRepository createAuthRepository() => const FakeAuthRepository();

  @override
  CatalogRepository createCatalogRepository() => const FakeCatalogRepository();

  @override
  OrderRepository createOrderRepository() => const FakeOrderRepository();

  @override
  ConversationRepository createConversationRepository() =>
      const FakeConversationRepository();

  @override
  ChannelGateway createChannelGateway() => const FakeWhatsAppChannelGateway();

  @override
  PaymentGateway createPaymentGateway() => const FakePaymentGateway();

  @override
  AutomationRepository createAutomationRepository() =>
      const FakeAutomationRepository();

  @override
  AiAssistantGateway createAiAssistantGateway() =>
      const FakeAiAssistantGateway();

  @override
  BillingGateway createBillingGateway() => const FakeBillingGateway();

  @override
  IntegrationsRepository createIntegrationsRepository() =>
      const FakeIntegrationsRepository();

  @override
  BusinessSettingsRepository createBusinessSettingsRepository() =>
      const FakeBusinessSettingsRepository();
}

final class SupabaseModuleFactory implements AppModuleFactory {
  const SupabaseModuleFactory({
    required this.isProduction,
    required this.playSubscriptionProductId,
  });

  final bool isProduction;
  final String playSubscriptionProductId;

  @override
  AuthRepository createAuthRepository() => const SupabaseAuthRepository();

  @override
  CatalogRepository createCatalogRepository() =>
      const SupabaseCatalogRepository();

  @override
  OrderRepository createOrderRepository() => const SupabaseOrderRepository();

  @override
  ConversationRepository createConversationRepository() =>
      const SupabaseConversationRepository();

  @override
  ChannelGateway createChannelGateway() =>
      const SupabaseWhatsAppChannelGateway();

  @override
  PaymentGateway createPaymentGateway() =>
      SupabasePaymentGateway(isSandbox: !isProduction);

  @override
  AutomationRepository createAutomationRepository() =>
      const SupabaseAutomationRepository();

  @override
  AiAssistantGateway createAiAssistantGateway() =>
      const ServerDeterministicAiGateway();

  @override
  BillingGateway createBillingGateway() =>
      GooglePlayBillingGateway(productId: playSubscriptionProductId);

  @override
  IntegrationsRepository createIntegrationsRepository() =>
      SupabaseIntegrationsRepository(isProduction: isProduction);

  @override
  BusinessSettingsRepository createBusinessSettingsRepository() =>
      const SupabaseBusinessSettingsRepository();
}

/// Composition Root del Monolito Modular: selecciona la familia de adaptadores
/// según [AppConfig.environment] y disponibilidad de configuración pública.
final appModuleFactoryProvider = Provider<AppModuleFactory>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.usesRemoteBackend) {
    return SupabaseModuleFactory(
      isProduction: config.environment == AppEnvironment.prod,
      playSubscriptionProductId: config.playSubscriptionProductId,
    );
  }
  return const FakeModuleFactory();
});

final domainEventBusProvider = Provider<DomainEventBus>((ref) {
  final bus = InMemoryDomainEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ref.watch(appModuleFactoryProvider).createAuthRepository(),
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => ref.watch(appModuleFactoryProvider).createCatalogRepository(),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => ref.watch(appModuleFactoryProvider).createOrderRepository(),
);

final conversationRepositoryProvider = Provider<ConversationRepository>(
  (ref) => ref.watch(appModuleFactoryProvider).createConversationRepository(),
);

final channelGatewayProvider = Provider<ChannelGateway>(
  (ref) => ref.watch(appModuleFactoryProvider).createChannelGateway(),
);

final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => ref.watch(appModuleFactoryProvider).createPaymentGateway(),
);

final automationRepositoryProvider = Provider<AutomationRepository>(
  (ref) => ref.watch(appModuleFactoryProvider).createAutomationRepository(),
);

final aiAssistantGatewayProvider = Provider<AiAssistantGateway>(
  (ref) => ref.watch(appModuleFactoryProvider).createAiAssistantGateway(),
);

final billingGatewayProvider = Provider<BillingGateway>(
  (ref) => ref.watch(appModuleFactoryProvider).createBillingGateway(),
);

final integrationsRepositoryProvider = Provider<IntegrationsRepository>(
  (ref) => ref.watch(appModuleFactoryProvider).createIntegrationsRepository(),
);

final businessSettingsRepositoryProvider = Provider<BusinessSettingsRepository>(
  (ref) =>
      ref.watch(appModuleFactoryProvider).createBusinessSettingsRepository(),
);
