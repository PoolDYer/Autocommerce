import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/data/fake_auth_repository.dart';
import '../../conversations/data/fake_conversation_repository.dart';
import '../../conversations/domain/conversation_models.dart';
import '../../orders/data/fake_order_repository.dart';
import '../../payments/domain/payment_models.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final threads = ref.watch(conversationsProvider);
    final orders = ref.watch(ordersProvider);

    final pendingHandoffs = threads
        .where((t) => t.state == ConversationState.humanHandoff)
        .length;
    final confirmedSalesMinor = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.verified ||
              o.payment.state == PaymentState.reconciledManually,
        )
        .fold<int>(0, (sum, o) => sum + o.totalMinor);
    final pendingPayments = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.pending ||
              o.payment.state == PaymentState.manualReview,
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              session?.businessName ?? 'AutoCommerce',
              style: const TextStyle(fontSize: 18),
            ),
            Text(
              '${session?.role.displayLabel ?? 'Invitado'} · Ayacucho (America/Lima)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ayuda',
            onPressed: () => context.push(AppRoutes.help),
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Estado de integraciones'),
                  const SizedBox(height: 10),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: 'WhatsApp: Simulador DEMO',
                        icon: Icons.chat_outlined,
                        tone: BadgeTone.info,
                      ),
                      StatusBadge(
                        label: 'Pagos: Sandbox pendiente',
                        icon: Icons.account_balance_wallet_outlined,
                        tone: BadgeTone.warning,
                      ),
                      StatusBadge(
                        label: 'Plan: Gratis (12/50 resp.)',
                        icon: Icons.workspace_premium_outlined,
                        tone: BadgeTone.success,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Resumen operativo de hoy'),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 340;
              final itemWidth = twoCols
                  ? (constraints.maxWidth - 10) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: MetricCard(
                      label: 'Ventas verificadas',
                      value: MoneyFormatter.formatPen(confirmedSalesMinor),
                      subtitle: 'Solo pagos confirmados',
                      icon: Icons.verified_outlined,
                      tone: BadgeTone.success,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: MetricCard(
                      label: 'Pedidos activos',
                      value: '${orders.length}',
                      subtitle: '$pendingPayments con pago pendiente',
                      icon: Icons.receipt_long_outlined,
                      tone: BadgeTone.info,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: MetricCard(
                      label: 'Conversaciones',
                      value: '${threads.length}',
                      subtitle: '$pendingHandoffs requieren operador',
                      icon: Icons.forum_outlined,
                      tone: pendingHandoffs > 0
                          ? BadgeTone.warning
                          : BadgeTone.success,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: const MetricCard(
                      label: 'Cuota mensual Free',
                      value: '12 / 50',
                      subtitle: 'Respuestas automáticas',
                      icon: Icons.auto_awesome_outlined,
                      tone: BadgeTone.neutral,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Accesos rápidos'),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Revisar pendientes de operador'),
                  subtitle: Text(
                    '$pendingHandoffs conversación(es) esperando respuesta humana',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(AppRoutes.conversations),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.auto_fix_high_outlined),
                  title: const Text('Automatización y handoff'),
                  subtitle: const Text(
                    'Reglas de horario, bienvenida y derivación humana',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.automation),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Planes y consumo'),
                  subtitle: const Text(
                    'Comparar Gratis, Pro Mensual y Pro Anual',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.billing),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
