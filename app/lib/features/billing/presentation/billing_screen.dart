import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/data/fake_auth_repository.dart';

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

    return Scaffold(
      appBar: AppBar(title: const Text('Planes y consumo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusBadge(
                    label: 'Plan actual: Gratis (DEMO)',
                    icon: Icons.workspace_premium_outlined,
                    tone: BadgeTone.success,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Consumo mensual controlado en servidor',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text('Respuestas automáticas: 12 / 50'),
                  const SizedBox(height: 4),
                  const LinearProgressIndicator(value: 12 / 50),
                  const SizedBox(height: 12),
                  const Text('Pedidos gestionados: 8 / 30'),
                  const SizedBox(height: 4),
                  const LinearProgressIndicator(value: 8 / 30),
                  const SizedBox(height: 12),
                  Text(
                    'Próximo reinicio de cuota: 1 de cada mes (America/Lima). '
                    'Al bajar a Gratis nunca se eliminan tus productos ni datos.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Comparación referencial de planes'),
          const SizedBox(height: 8),
          _PlanCard(
            title: 'Gratis',
            priceText: MoneyFormatter.formatPen(0),
            cadence: 'Sin método de pago',
            highlights: const [
              '1 negocio · 1 usuario · 20 productos activos',
              '50 respuestas automáticas / mes',
              '30 pedidos gestionados / mes',
            ],
            isCurrent: true,
          ),
          const SizedBox(height: 10),
          _PlanCard(
            title: 'Mensual Pro',
            priceText: '${MoneyFormatter.formatPen(3990)} / mes*',
            cadence: 'Google Play Billing (Fase 8)',
            highlights: const [
              '1 negocio · hasta 3 usuarios · 200 productos activos',
              '500 respuestas automáticas / mes (cuota interna)',
              '300 pedidos gestionados / mes · reportes ampliados',
            ],
            isCurrent: false,
          ),
          const SizedBox(height: 10),
          _PlanCard(
            title: 'Anual Pro',
            priceText: '${MoneyFormatter.formatPen(37990)} / año*',
            cadence: 'Renovación anual con reinicio mensual de cuota',
            highlights: const [
              'Mismas prestaciones y cuotas mensuales que Pro Mensual',
              'Verificación server-side con Google Play Developer API',
              'Recuperación de compras y gestión en Google Play',
            ],
            isCurrent: false,
          ),
          const SizedBox(height: 12),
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

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.priceText,
    required this.cadence,
    required this.highlights,
    required this.isCurrent,
  });

  final String title;
  final String priceText;
  final String cadence;
  final List<String> highlights;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  priceText,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(cadence, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            for (final line in highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(line)),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            if (isCurrent)
              const StatusBadge(
                label: 'Plan activo',
                icon: Icons.check_circle_outline,
                tone: BadgeTone.success,
              )
            else
              OutlinedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Las suscripciones se habilitarán en Fase 8 mediante Google Play Billing y backend verificado.',
                      ),
                    ),
                  );
                },
                child: const Text('Disponible en Fase 8 (Play Billing)'),
              ),
          ],
        ),
      ),
    );
  }
}
