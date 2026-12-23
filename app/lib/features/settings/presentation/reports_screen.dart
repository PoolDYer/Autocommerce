import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../orders/data/fake_order_repository.dart';
import '../../payments/domain/payment_models.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final verifiedTotal = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.verified ||
              o.payment.state == PaymentState.reconciledManually,
        )
        .fold<int>(0, (sum, o) => sum + o.totalMinor);
    final pendingTotal = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.pending ||
              o.payment.state == PaymentState.manualReview,
        )
        .fold<int>(0, (sum, o) => sum + o.totalMinor);

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StatusBadge(
            label: 'Período: Mes en curso · Datos DEMO',
            icon: Icons.calendar_today_outlined,
            tone: BadgeTone.info,
          ),
          const SizedBox(height: 16),
          MetricCard(
            label: 'Ventas verificadas / conciliadas',
            value: MoneyFormatter.formatPen(verifiedTotal),
            subtitle: 'No incluye pagos sin verificación',
            icon: Icons.verified_outlined,
            tone: BadgeTone.success,
          ),
          const SizedBox(height: 10),
          MetricCard(
            label: 'Monto pendiente de confirmación',
            value: MoneyFormatter.formatPen(pendingTotal),
            subtitle: 'En espera de pasarela o revisión humana',
            icon: Icons.hourglass_top_outlined,
            tone: BadgeTone.warning,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'La exportación CSV forma parte del alcance P1 después de estabilizar P0.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Exportar reporte CSV (P1)'),
          ),
        ],
      ),
    );
  }
}
