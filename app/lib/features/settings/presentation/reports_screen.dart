import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/sales_chart.dart';
import '../../orders/application/orders_controller.dart';
import '../application/settings_providers.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    final orders = ref.read(ordersProvider);
    if (orders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay pedidos para exportar aún.')),
      );
      return;
    }

    try {
      final csv = const BuildSalesReportUseCase().buildOrdersCsv(orders);
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final file = File('${dir.path}/inbly_pedidos_$stamp.csv');
      await file.writeAsString(csv);
      await Share.shareXFiles([
        XFile(file.path, mimeType: 'text/csv'),
      ], subject: 'Reporte de pedidos Inbly ($stamp)');
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo generar el archivo CSV en este dispositivo.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(salesReportProvider);
    final config = ref.watch(appConfigProvider);
    final remoteSeries =
        ref.watch(remoteSalesSeriesProvider(true)).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          MotionEntrance(
            child: SalesChart(
              currentMinor: report.verifiedSales.minorUnits,
              monthly: true,
              useIllustrativeHistory: config.isDemoMode,
              remoteSeries: [
                for (final p in remoteSeries)
                  (label: p.label, amountMinor: p.amountMinor),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Mes en curso',
            subtitle: config.isDemoMode
                ? 'El historial de ventas usa datos de ejemplo.'
                : 'Agregados reales de ventas confirmadas.',
          ),
          const SizedBox(height: 12),
          MotionEntrance(
            index: 1,
            child: MetricCard(
              label: 'Ventas confirmadas',
              value: report.verifiedSales.format(),
              icon: LucideIcons.badgeCheck,
              tone: BadgeTone.success,
            ),
          ),
          const SizedBox(height: 12),
          MotionEntrance(
            index: 2,
            child: MetricCard(
              label: 'Por confirmar',
              value: report.pendingPaymentsAmount.format(),
              subtitle: 'En espera de pasarela o revisión humana',
              icon: LucideIcons.hourglass,
              tone: BadgeTone.warning,
            ),
          ),
          const SizedBox(height: 14),
          MotionEntrance(
            index: 4,
            child: OutlinedButton.icon(
              onPressed: () => _exportCsv(context, ref),
              icon: const Icon(LucideIcons.download, size: 18),
              label: const Text('Exportar reporte CSV'),
            ),
          ),
        ],
      ),
    );
  }
}
