import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../application/integrations_providers.dart';
import '../domain/integration_models.dart';

class IntegrationsScreen extends ConsumerWidget {
  const IntegrationsScreen({super.key});

  Future<void> _configureWhatsApp(
    BuildContext context,
    WidgetRef ref,
    IntegrationSummary item,
  ) async {
    final controller = TextEditingController(
      text: item.externalAccountId ?? '',
    );
    var connected = item.isConnected;

    final result = await showDialog<({String phoneNumberId, bool connected})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          scrollable: true,
          title: const Text('Vincular WhatsApp Cloud API'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ingresa el Phone Number ID público de Meta for Developers. '
                'El Access Token y App Secret se configuran únicamente en Supabase Secrets.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp Phone Number ID',
                  hintText: 'Ej. 102938475610293',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Canal activo'),
                value: connected,
                onChanged: (v) => setState(() => connected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop((
                phoneNumberId: controller.text.trim(),
                connected: connected,
              )),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result == null || !context.mounted) return;

    final res = await ref
        .read(integrationsProvider.notifier)
        .saveConnection(
          channelType: 'whatsapp',
          externalAccountId: result.phoneNumberId,
          connected: result.connected,
        );
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (_) => 'Integración de WhatsApp actualizada.',
      onFailure: (e) => e.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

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
      body: MotionList(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionIntro(
            icon: Icons.hub_outlined,
            title: 'Canales y pagos',
            description:
                'Administra las conexiones oficiales del negocio sin exponer secretos en la app.',
          ),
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
                          color: Theme.of(context).colorScheme.primary,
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
                          : (item.isConnected
                                ? Icons.check_circle_outline
                                : Icons.hourglass_empty_outlined),
                      tone: item.isConnected
                          ? (item.mode == IntegrationMode.mock
                                ? BadgeTone.warning
                                : BadgeTone.success)
                          : BadgeTone.neutral,
                    ),
                    const SizedBox(height: 10),
                    Text(item.securityNote),
                    if (item.id == 'whatsapp') ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _configureWhatsApp(context, ref, item),
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Configurar Phone Number ID'),
                      ),
                    ],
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
