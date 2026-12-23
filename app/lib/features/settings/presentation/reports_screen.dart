import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../application/settings_providers.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(salesReportProvider);
    final verifiedSoles = report.verifiedSales.minorUnits / 100.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          const MotionEntrance(
            index: 0,
            child: StatusBadge(
              label: 'Período: Mes en curso · Datos DEMO',
              icon: LucideIcons.calendar,
              tone: BadgeTone.info,
            ),
          ),
          const SizedBox(height: 14),
          MotionEntrance(
            index: 1,
            child: MetricCard(
              label: 'Ventas verificadas / conciliadas',
              value: report.verifiedSales.format(),
              subtitle: 'No incluye pagos sin verificación',
              icon: LucideIcons.badgeCheck,
              tone: BadgeTone.success,
            ),
          ),
          const SizedBox(height: 12),
          MotionEntrance(
            index: 2,
            child: MetricCard(
              label: 'Monto pendiente de confirmación',
              value: report.pendingPaymentsAmount.format(),
              subtitle: 'En espera de pasarela o revisión humana',
              icon: LucideIcons.hourglass,
              tone: BadgeTone.warning,
            ),
          ),
          const SizedBox(height: 14),
          MotionEntrance(
            index: 3,
            child: ExecutiveRevenueChart(
              caption: 'Evolución de ventas confirmadas (PEN)',
              dayLabels: const ['S1', 'S2', 'S3', 'Actual'],
              dailyTotalsSoles: [
                420,
                560,
                610,
                verifiedSoles < 49 ? 49 : verifiedSoles,
              ],
            ),
          ),
          const SizedBox(height: 18),
          MotionEntrance(
            index: 4,
            child: OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'La exportación CSV forma parte del alcance P1 después de estabilizar P0.',
                    ),
                  ),
                );
              },
              icon: const Icon(LucideIcons.download, size: 18),
              label: const Text('Exportar reporte CSV (P1)'),
            ),
          ),
        ],
      ),
    );
  }
}
