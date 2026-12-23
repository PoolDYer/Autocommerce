import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/data/fake_auth_repository.dart';

class BusinessHubScreen extends ConsumerWidget {
  const BusinessHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isOwner = session?.canManageBillingAndSecrets ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Negocio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session?.businessName ?? 'Sin negocio activo',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${session?.displayName ?? 'Invitado'} · ${session?.email ?? ''}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  StatusBadge(
                    label: 'Rol: ${session?.role.displayLabel ?? 'Sin rol'}',
                    icon: isOwner
                        ? Icons.admin_panel_settings_outlined
                        : Icons.support_agent_outlined,
                    tone: isOwner ? BadgeTone.info : BadgeTone.warning,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Operación del comercio'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('Configuración de negocio'),
                  subtitle: const Text(
                    'Horarios, FAQ, ubicación comercial y entrega',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.businessConfig),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.smart_toy_outlined),
                  title: const Text('Automatización'),
                  subtitle: const Text(
                    'Asistente, horarios de respuesta y derivación humana',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.automation),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: const Text('Integraciones oficiales'),
                  subtitle: Text(
                    isOwner
                        ? 'WhatsApp Cloud API y pasarela sandbox'
                        : 'Solo visible y gestionable por el Propietario',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.integrations),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.bar_chart_outlined),
                  title: const Text('Reportes'),
                  subtitle: const Text(
                    'Ventas verificadas, consultas y exportación futura',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.reports),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Suscripción, cuenta y soporte'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Planes y consumo'),
                  subtitle: Text(
                    isOwner
                        ? 'Plan Gratis · Comparar Pro mensual y anual'
                        : 'Solo el Propietario administra suscripciones',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.billing),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.security_outlined),
                  title: const Text('Cuenta y seguridad'),
                  subtitle: const Text(
                    'Perfil, roles, cierre de sesión y eliminación de cuenta',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.accountSecurity),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.tune_outlined),
                  title: const Text('Asistente de configuración inicial'),
                  subtitle: const Text('Revisar onboarding del negocio'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.onboarding),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Ayuda y guía oficial'),
                  subtitle: const Text(
                    'Conexión paso a paso y resolución de problemas',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.help),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
