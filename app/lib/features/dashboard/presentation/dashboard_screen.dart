import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../application/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todaySoles = summary.verifiedSales.minorUnits / 100.0;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            InitialsAvatar(
              name: session?.businessName ?? 'AutoCommerce',
              radius: 18,
              tone: BadgeTone.info,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session?.businessName ?? 'AutoCommerce',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    '${session?.role.displayLabel ?? 'Invitado'} · Ayacucho (America/Lima)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reportes',
            onPressed: () => context.push(AppRoutes.reports),
            icon: const Icon(LucideIcons.chartColumn, size: 21),
          ),
          IconButton(
            tooltip: 'Ayuda',
            onPressed: () => context.push(AppRoutes.help),
            icon: const Icon(LucideIcons.circleHelp, size: 21),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Executive Hero Card
          MotionEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: isDark
                    ? AppColors.darkHeroGradient
                    : AppColors.heroGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: isDark
                    ? const []
                    : const [
                        BoxShadow(
                          color: Color(0x2B0F3D6E),
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x24FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.shieldCheck,
                              size: 14,
                              color: Color(0xFF6EE7B7),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Plan ${summary.planDisplayLabel} · '
                              '${summary.usedMonthlyAutoReplies}/${summary.maxMonthlyAutoReplies} resp.',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        LucideIcons.sparkles,
                        size: 18,
                        color: Color(0xFF93C5FD),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ventas verificadas de hoy',
                    style: TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: Text(
                      summary.verifiedSales.format(),
                      key: ValueKey(summary.verifiedSales.minorUnits),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeroPill(
                        icon: LucideIcons.messageSquare,
                        label: 'WhatsApp: Simulador DEMO',
                      ),
                      _HeroPill(
                        icon: LucideIcons.wallet,
                        label: 'Pagos: Sandbox',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.go(AppRoutes.conversations),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primaryDeep,
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(LucideIcons.messageSquare, size: 17),
                          label: const Text('Bandeja'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go(AppRoutes.orders),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0x55FFFFFF)),
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(LucideIcons.receiptText, size: 17),
                          label: const Text('Pedidos'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const MotionEntrance(
            index: 1,
            child: SectionHeader(
              title: 'Resumen operativo de hoy',
              subtitle:
                  'Indicadores sincronizados con pedidos y conversaciones',
            ),
          ),
          const SizedBox(height: 12),
          MotionEntrance(
            index: 2,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final twoCols = constraints.maxWidth >= 340;
                final itemWidth = twoCols
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: MetricCard(
                        label: 'Ventas verificadas',
                        value: summary.verifiedSales.format(),
                        subtitle: 'Solo pagos confirmados',
                        icon: LucideIcons.badgeCheck,
                        tone: BadgeTone.success,
                        onTap: () => context.push(AppRoutes.reports),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: MetricCard(
                        label: 'Pedidos activos',
                        value: '${summary.activeOrdersCount}',
                        subtitle:
                            '${summary.pendingPaymentsCount} con pago pendiente',
                        icon: LucideIcons.receiptText,
                        tone: BadgeTone.info,
                        onTap: () => context.go(AppRoutes.orders),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: MetricCard(
                        label: 'Conversaciones',
                        value: '${summary.conversationsCount}',
                        subtitle: summary.pendingHandoffsCount == 1
                            ? '1 requiere operador'
                            : '${summary.pendingHandoffsCount} requieren operador',
                        icon: LucideIcons.messagesSquare,
                        tone: summary.pendingHandoffsCount > 0
                            ? BadgeTone.warning
                            : BadgeTone.success,
                        onTap: () => context.go(AppRoutes.conversations),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: MetricCard(
                        label: 'Cuota ${summary.planDisplayLabel}',
                        value:
                            '${summary.usedMonthlyAutoReplies} / ${summary.maxMonthlyAutoReplies}',
                        subtitle: 'Respuestas automáticas',
                        icon: LucideIcons.sparkles,
                        tone: BadgeTone.neutral,
                        onTap: () => context.push(AppRoutes.billing),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          MotionEntrance(
            index: 3,
            child: ExecutiveRevenueChart(
              dayLabels: const [
                'Lun',
                'Mar',
                'Mié',
                'Jue',
                'Vie',
                'Sáb',
                'Hoy',
              ],
              dailyTotalsSoles: [
                125,
                168,
                142,
                210,
                256,
                312,
                todaySoles < 40 ? 49 : todaySoles,
              ],
            ),
          ),
          const SizedBox(height: 20),
          const MotionEntrance(
            index: 4,
            child: SectionHeader(title: 'Accesos rápidos'),
          ),
          const SizedBox(height: 10),
          MotionEntrance(
            index: 5,
            child: Column(
              children: [
                _QuickActionTile(
                  icon: LucideIcons.headset,
                  tone: BadgeTone.warning,
                  title: 'Revisar pendientes de operador',
                  subtitle:
                      '${summary.pendingHandoffsCount} conversación(es) esperando respuesta humana',
                  onTap: () => context.go(AppRoutes.conversations),
                ),
                const SizedBox(height: 10),
                _QuickActionTile(
                  icon: LucideIcons.bot,
                  tone: BadgeTone.info,
                  title: 'Automatización y handoff',
                  subtitle: 'Reglas de horario, bienvenida y derivación humana',
                  onTap: () => context.push(AppRoutes.automation),
                ),
                const SizedBox(height: 10),
                _QuickActionTile(
                  icon: LucideIcons.crown,
                  tone: BadgeTone.success,
                  title: 'Planes y consumo',
                  subtitle: 'Comparar Gratis, Pro Mensual y Pro Anual',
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

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x2EFFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final BadgeTone tone;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (tone) {
      BadgeTone.success => (AppColors.successContainer, AppColors.success),
      BadgeTone.warning => (AppColors.warningContainer, AppColors.warning),
      BadgeTone.danger => (AppColors.dangerContainer, AppColors.danger),
      BadgeTone.info => (AppColors.infoContainer, AppColors.info),
      BadgeTone.neutral => (
        Theme.of(context).colorScheme.surfaceContainerHighest,
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    };

    return TactileCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
