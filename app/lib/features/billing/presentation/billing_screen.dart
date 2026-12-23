import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../application/billing_providers.dart';

class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isOwner = session?.canManageBillingAndSecrets ?? false;

    if (!isOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Planes y consumo')),
        body: const StateFeedbackView(
          kind: ViewStateKind.planLimit,
          title: 'Solo el Propietario gestiona suscripciones',
          description:
              'El rol Operador no tiene acceso a facturación ni tokens de compra.',
        ),
      );
    }

    final snapshot = ref.watch(billingSnapshotProvider);
    final plans = ref.watch(availablePlansProvider);
    final activePolicy = snapshot.quotaPolicy;

    return Scaffold(
      appBar: AppBar(title: const Text('Planes y consumo')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          MotionEntrance(
            index: 0,
            child: TactileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(
                    label:
                        'Plan actual: ${snapshot.activeTier.displayLabel}'
                        '${snapshot.isSimulated ? ' (DEMO)' : ''}',
                    icon: LucideIcons.crown,
                    tone: BadgeTone.success,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Consumo mensual controlado en servidor',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  _QuotaMeter(
                    label: 'Respuestas automáticas',
                    used: snapshot.usedMonthlyAutoReplies,
                    limit: activePolicy.maxMonthlyAutoReplies,
                    progress: snapshot.autoRepliesProgress,
                  ),
                  const SizedBox(height: 12),
                  _QuotaMeter(
                    label: 'Pedidos gestionados',
                    used: snapshot.usedMonthlyOrders,
                    limit: activePolicy.maxMonthlyOrders,
                    progress: snapshot.ordersProgress,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Próximo reinicio de cuota: ${snapshot.resetDateLabel}. '
                    'Al bajar a Gratis nunca se eliminan tus productos ni datos.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const MotionEntrance(
            index: 1,
            child: SectionHeader(title: 'Comparación referencial de planes'),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < plans.length; i++) ...[
            MotionEntrance(
              index: i + 2,
              child: _PlanCard(
                policy: plans[i],
                isCurrent: plans[i].tier == snapshot.activeTier,
                onSimulateSelect: () {
                  ref
                      .read(billingSnapshotProvider.notifier)
                      .simulatePlanChange(plans[i].tier);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Plan simulado en DEMO: ${plans[i].tier.displayLabel} '
                        '(sin cobro real · Play Billing real en Fase 8).',
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            '* Precios referenciales de diseño. En Fase 8 el precio oficial se obtendrá dinámicamente desde Google Play Billing según el país del usuario.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuotaMeter extends StatelessWidget {
  const _QuotaMeter({
    required this.label,
    required this.used,
    required this.limit,
    required this.progress,
  });

  final String label;
  final int used;
  final int limit;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '$used / $limit',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.policy,
    required this.isCurrent,
    required this.onSimulateSelect,
  });

  final PlanQuotaPolicy policy;
  final bool isCurrent;
  final VoidCallback onSimulateSelect;

  String get _priceLabel => switch (policy.tier) {
    PlanTier.free => policy.referencePrice.format(),
    PlanTier.proMonthly => '${policy.referencePrice.format()} / mes*',
    PlanTier.proAnnual => '${policy.referencePrice.format()} / año*',
  };

  List<String> get _highlights => [
    '${policy.maxBusinesses} negocio · hasta ${policy.maxUsers} '
        '${policy.maxUsers == 1 ? 'usuario' : 'usuarios'} · '
        '${policy.maxActiveProducts} productos activos',
    '${policy.maxMonthlyAutoReplies} respuestas automáticas / mes',
    '${policy.maxMonthlyOrders} pedidos gestionados / mes',
  ];

  @override
  Widget build(BuildContext context) {
    final isRecommended = policy.tier == PlanTier.proAnnual;

    return TactileCard(
      borderColor: isCurrent
          ? AppColors.success
          : (isRecommended ? AppColors.primary : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  policy.tier.displayLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _priceLabel,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            policy.cadenceLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (final line in _highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.check,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(line)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          if (isCurrent)
            const StatusBadge(
              label: 'Plan activo',
              icon: LucideIcons.circleCheck,
              tone: BadgeTone.success,
            )
          else
            SizedBox(
              width: double.infinity,
              child: isRecommended
                  ? FilledButton(
                      onPressed: onSimulateSelect,
                      child: const Text(
                        'Simular cambio en DEMO (Play Billing)',
                      ),
                    )
                  : OutlinedButton(
                      onPressed: onSimulateSelect,
                      child: const Text(
                        'Simular cambio en DEMO (Play Billing)',
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
