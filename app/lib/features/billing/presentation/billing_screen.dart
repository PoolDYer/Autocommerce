import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/domain/plan_quota_policy.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../application/billing_providers.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _processing = false;

  Future<void> _selectPlan(PlanTier tier, bool isSimulated) async {
    if (isSimulated) {
      ref.read(billingSnapshotProvider.notifier).simulatePlanChange(tier);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Plan simulado en DEMO: ${tier.displayLabel} (sin cobro real).',
          ),
        ),
      );
      return;
    }

    setState(() => _processing = true);
    final res = await ref
        .read(billingSnapshotProvider.notifier)
        .purchasePlan(tier);
    if (!mounted) return;
    setState(() => _processing = false);

    final msg = res.fold(
      onSuccess: (snap) =>
          'Suscripción verificada: ${snap.activeTier.displayLabel}.',
      onFailure: (error) => error.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _restorePurchases() async {
    setState(() => _processing = true);
    final res = await ref
        .read(billingSnapshotProvider.notifier)
        .restorePurchases();
    if (!mounted) return;
    setState(() => _processing = false);
    final msg = res.fold(
      onSuccess: (snap) =>
          'Estado sincronizado: ${snap.activeTier.displayLabel} (${snap.subscriptionStateLabel}).',
      onFailure: (e) => e.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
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
      appBar: AppBar(
        title: const Text('Planes y consumo'),
        actions: [
          if (!snapshot.isSimulated)
            TextButton(
              onPressed: _processing ? null : _restorePurchases,
              child: const Text('Restaurar'),
            ),
        ],
      ),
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
                        '${snapshot.isSimulated ? ' (DEMO)' : ' · ${snapshot.subscriptionStateLabel}'}',
                    icon: LucideIcons.crown,
                    tone: BadgeTone.success,
                  ),
                  if (snapshot.expiresAtLabel != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Vigencia hasta: ${snapshot.expiresAtLabel}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Uso de este mes',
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
            child: SectionHeader(title: 'Compara los planes'),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < plans.length; i++) ...[
            MotionEntrance(
              index: i + 2,
              child: _PlanCard(
                policy: plans[i],
                isCurrent: plans[i].tier == snapshot.activeTier,
                isSimulated: snapshot.isSimulated,
                isProcessing: _processing,
                onSelect: () =>
                    _selectPlan(plans[i].tier, snapshot.isSimulated),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            snapshot.isSimulated
                ? '* Precios de referencia. Los cambios en la demo no generan cobros.'
                : '* Los pagos de suscripción son procesados por Google Play y verificados en servidor.',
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
            MotionValue(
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
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 440),
            curve: MotionTokens.emphasized,
            builder: (_, value, _) => LinearProgressIndicator(value: value),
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
    required this.isSimulated,
    required this.isProcessing,
    required this.onSelect,
  });

  final PlanQuotaPolicy policy;
  final bool isCurrent;
  final bool isSimulated;
  final bool isProcessing;
  final VoidCallback onSelect;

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
    final buttonText = isSimulated
        ? 'Probar plan en la demo'
        : (policy.tier == PlanTier.free
              ? 'Gestionar en Google Play'
              : 'Suscribirme con Google Play');

    return TactileCard(
      borderColor: isCurrent
          ? BadgeTone.success.colors(context).$2
          : (isRecommended ? Theme.of(context).colorScheme.primary : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                policy.tier.displayLabel,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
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
                  Icon(
                    LucideIcons.check,
                    size: 16,
                    color: BadgeTone.success.colors(context).$2,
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
                      onPressed: isProcessing ? null : onSelect,
                      child: Text(buttonText),
                    )
                  : OutlinedButton(
                      onPressed: isProcessing ? null : onSelect,
                      child: Text(buttonText),
                    ),
            ),
        ],
      ),
    );
  }
}
