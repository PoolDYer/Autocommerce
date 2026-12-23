import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../payments/domain/payment_models.dart';
import '../data/fake_order_repository.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.orderId, super.key});

  final String orderId;

  Future<void> _confirmManualReconciliation(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualReconciliationDialog(),
    );

    if (reason == null || !context.mounted) {
      return;
    }

    final ok = ref.read(ordersProvider.notifier).reconcileManually(id, reason);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Pago marcado como conciliado manualmente (DEMO).'
              : 'No se pudo conciliar manualmente este estado de pago.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final match = orders.where((o) => o.id == orderId);

    if (match.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle de pedido')),
        body: const StateFeedbackView(
          kind: ViewStateKind.empty,
          title: 'Pedido no encontrado',
          description: 'No se encontró el pedido solicitado en los datos DEMO.',
        ),
      );
    }

    final order = match.first;
    final nextStates = order.state.allowedNextStates;

    return Scaffold(
      appBar: AppBar(title: Text('Pedido ${order.code}')),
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
                    order.customerName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('${order.fulfillmentType} · ${order.updatedAtLabel}'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: 'Pedido: ${order.state.displayLabel}',
                        icon: Icons.receipt_long_outlined,
                        tone: BadgeTone.info,
                      ),
                      StatusBadge(
                        label: 'Pago: ${order.payment.state.displayLabel}',
                        icon: Icons.payments_outlined,
                        tone: order.payment.state == PaymentState.verified
                            ? BadgeTone.success
                            : BadgeTone.warning,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Ítems (snapshot de precio)'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final item in order.items)
                  ListTile(
                    title: Text(item.nameSnapshot),
                    subtitle: Text(
                      '${item.quantity} × ${MoneyFormatter.formatPen(item.unitPriceMinor)}',
                    ),
                    trailing: Text(
                      MoneyFormatter.formatPen(item.subtotalMinor),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const Divider(),
                ListTile(
                  title: const Text(
                    'Total calculado',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: Text(
                    MoneyFormatter.formatPen(order.totalMinor),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Estado de cobro'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.payment.providerLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text('Referencia: ${order.payment.reference}'),
                  if (order.payment.reconciliationNote != null) ...[
                    const SizedBox(height: 6),
                    Text(order.payment.reconciliationNote!),
                  ],
                  if (order.payment.state == PaymentState.manualReview ||
                      order.payment.state == PaymentState.pending) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _confirmManualReconciliation(context, ref, order.id),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Conciliar manualmente (auditado)'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (nextStates.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionHeader(title: 'Transiciones permitidas'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final next in nextStates)
                  FilledButton.tonal(
                    onPressed: () {
                      ref
                          .read(ordersProvider.notifier)
                          .transitionOrder(order.id, next);
                    },
                    child: Text('Pasar a ${next.displayLabel}'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ManualReconciliationDialog extends StatefulWidget {
  const _ManualReconciliationDialog();

  @override
  State<_ManualReconciliationDialog> createState() =>
      _ManualReconciliationDialogState();
}

class _ManualReconciliationDialogState
    extends State<_ManualReconciliationDialog> {
  final _reasonController = TextEditingController(
    text: 'Verificado en cuenta del comercio (DEMO)',
  );
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _errorText = 'Ingresa un motivo para auditoría.');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Conciliación manual'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Esta acción se registra separadamente de una verificación automática del proveedor y queda en auditoría.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonController,
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'Motivo de conciliación',
              errorText: _errorText,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Registrar conciliación'),
        ),
      ],
    );
  }
}
