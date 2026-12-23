import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../application/integrations_providers.dart';
import '../domain/integration_models.dart';

class IntegrationsScreen extends ConsumerWidget {
  const IntegrationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isOwner = session?.canManageBillingAndSecrets ?? false;

    if (!isOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Integraciones')),
        body: const StateFeedbackView(
          kind: ViewStateKind.sessionExpired,
          title: 'Acceso restringido al Propietario',
          description:
              'Por seguridad, el rol Operador no puede consultar ni modificar integraciones ni credenciales del negocio.',
        ),
      );
    }

    final integrations = ref.watch(integrationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Integraciones')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StatusBadge(
            label: 'Separación estricta: Mock · Sandbox · Producción',
            icon: Icons.security_outlined,
            tone: BadgeTone.info,
          ),
          const SizedBox(height: 16),
          for (final item in integrations) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          item.id == 'whatsapp'
                              ? Icons.chat_outlined
                              : Icons.account_balance_wallet_outlined,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    StatusBadge(
                      label: item.statusLabel,
                      icon: item.mode == IntegrationMode.mock
                          ? Icons.science_outlined
                          : Icons.hourglass_empty_outlined,
                      tone: item.isConnected
                          ? BadgeTone.warning
                          : BadgeTone.neutral,
                    ),
                    const SizedBox(height: 10),
                    Text(item.securityNote),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
