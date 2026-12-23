import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../domain/integration_models.dart';

final integrationsProvider = Provider<List<IntegrationSummary>>(
  (ref) => ref.watch(integrationsRepositoryProvider).loadIntegrations(),
);
