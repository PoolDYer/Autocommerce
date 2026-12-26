import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/product_photo.dart';
import '../../../shared/widgets/sales_chart.dart';
import '../../orders/application/orders_controller.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../../settings/application/settings_providers.dart';
import '../application/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final config = ref.watch(appConfigProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    final orders = ref.watch(ordersProvider);
    final dailySeries =
        ref.watch(remoteSalesSeriesProvider(false)).value ?? const [];
    final t = Theme.of(context);
    final c = t.colorScheme;
    final pending = summary.pendingHandoffsCount;
    final name = session?.businessName ?? 'Inbly';
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.replaceFirst(RegExp(r' \(DEMO\)$'), ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Resumen operativo de hoy',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.bodySmall?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: 'Reportes',
            style: IconButton.styleFrom(
              backgroundColor: c.surface,
              foregroundColor: c.onSurface,
            ),
            onPressed: () => context.push(AppRoutes.reports),
            icon: const Icon(LucideIcons.chartColumn, size: 20),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              tooltip: 'Cuenta y seguridad',
              onPressed: () => context.push(AppRoutes.accountSecurity),
              padding: EdgeInsets.zero,
              icon: InitialsAvatar(
                name: session?.displayName ?? name,
                radius: 20,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        cacheExtent: 480,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: [
          MotionEntrance(
            child: RepaintBoundary(
              child: SalesChart(
                currentMinor: summary.verifiedSales.minorUnits,
                useIllustrativeHistory: config.isDemoMode,
                remoteSeries: [
                  for (final p in dailySeries)
                    (label: p.label, amountMinor: p.amountMinor),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          MotionEntrance(
            index: 1,
            child: LayoutBuilder(
              builder: (context, box) {
                final width =
                    box.maxWidth < 275 ||
                        MediaQuery.textScalerOf(context).scale(14) > 20
                    ? box.maxWidth
                    : (box.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: width,
                      child: _Shortcut(
                        title: 'Pedidos',
                        value: summary.activeOrdersCount,
                        detail: '${summary.pendingPaymentsCount} por cobrar',
                        icon: LucideIcons.shoppingBag,
                        onTap: () => context.go(AppRoutes.orders),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _Shortcut(
                        title: 'Chats',
                        value: summary.conversationsCount,
                        detail: '$pending en espera',
                        icon: LucideIcons.messagesSquare,
                        alternate: true,
                        onTap: () => context.go(AppRoutes.conversations),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          MotionEntrance(
            index: 2,
            child: SectionHeader(
              title: 'Pedidos recientes',
              action: TextButton(
                onPressed: () => context.go(AppRoutes.orders),
                child: const Text('Ver todos'),
              ),
            ),
          ),
          const SizedBox(height: 3),
          MotionEntrance(
            index: 3,
            child: Card(
              child: Column(
                children: [
                  if (orders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Aún no hay pedidos'),
                    ),
                  for (final order in orders.take(3)) ...[
                    if (order != orders.first)
                      const Divider(indent: 78, endIndent: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () =>
                          context.push(AppRoutes.orderDetail(order.id)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Hero(
                              tag: 'order-photo-${order.id}',
                              child: ProductPhoto(
                                id: order.items.firstOrNull?.productId,
                                size: 50,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.customerName.replaceFirst(
                                      RegExp(r' \(DEMO\)$'),
                                      '',
                                    ),
                                    style: t.textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${order.code} · ${order.updatedAtLabel.split(" · ").last}',
                                    style: t.textTheme.bodySmall?.copyWith(
                                      color: c.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * .29,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      order.totalMoney.format(),
                                      style: t.textTheme.titleSmall,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    order.state.displayLabel,
                                    textAlign: TextAlign.right,
                                    style: t.textTheme.labelSmall?.copyWith(
                                      color: c.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          MotionEntrance(
            index: 4,
            child: TactileCard(
              onTap: () => context.push(AppRoutes.billing),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.bot,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Plan ${summary.planDisplayLabel}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      MotionValue(
                        '${summary.usedMonthlyAutoReplies} / ${summary.maxMonthlyAutoReplies}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TweenAnimationBuilder<double>(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 480),
                    tween: Tween(
                      begin: 0,
                      end: summary.maxMonthlyAutoReplies == 0
                          ? 0
                          : (summary.usedMonthlyAutoReplies /
                                    summary.maxMonthlyAutoReplies)
                                .clamp(0.0, 1.0),
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (_, value, _) =>
                        LinearProgressIndicator(value: value),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Respuestas automáticas este mes',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          MotionEntrance(
            index: 5,
            child: Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(LucideIcons.headset),
                    title: const Text('Atención manual'),
                    subtitle: Text('$pending en espera de un operador'),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => context.go(AppRoutes.conversations),
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading: const Icon(LucideIcons.bot),
                    title: const Text('Asistente automático'),
                    subtitle: const Text('Horarios y respuestas'),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => context.push(AppRoutes.automation),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.onTap,
    this.alternate = false,
  });
  final String title, detail;
  final int value;
  final IconData icon;
  final VoidCallback onTap;
  final bool alternate;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final colors = t.colorScheme;
    final bg = alternate ? colors.tertiaryContainer : colors.primaryContainer;
    final fg = alternate
        ? colors.onTertiaryContainer
        : colors.onPrimaryContainer;
    return TactileCard(
      color: bg,
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: t.textTheme.titleSmall?.copyWith(color: fg),
                ),
              ),
              Icon(LucideIcons.arrowUpRight, color: fg, size: 16),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MotionValue(
                '$value',
                style: t.textTheme.headlineMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                detail,
                style: t.textTheme.bodySmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
