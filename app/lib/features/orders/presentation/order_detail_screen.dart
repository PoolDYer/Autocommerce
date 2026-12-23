import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../payments/domain/payment_models.dart';
import '../application/orders_controller.dart';
import '../domain/order_models.dart';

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

    final result = ref
        .read(ordersProvider.notifier)
        .reconcileManually(id, reason);
    final message = result.fold(
      onSuccess: (_) => 'Pago marcado como conciliado manualmente (DEMO).',
      onFailure: (error) => error.userMessage,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          MotionEntrance(
            index: 0,
            child: TactileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialsAvatar(name: order.customerName, radius: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.customerName,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${order.fulfillmentType} · ${order.updatedAtLabel}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _OrderProgressStrip(currentState: order.state),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: 'Pedido: ${order.state.displayLabel}',
                        icon: LucideIcons.packageCheck,
                        tone: BadgeTone.info,
                      ),
                      StatusBadge(
                        label: 'Pago: ${order.payment.state.displayLabel}',
                        icon: LucideIcons.creditCard,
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
          const SizedBox(height: 18),
          const MotionEntrance(
            index: 1,
            child: SectionHeader(title: 'Ítems (snapshot de precio)'),
          ),
          const SizedBox(height: 8),
          MotionEntrance(
            index: 2,
            child: Card(
              child: Column(
                children: [
                  for (final item in order.items)
                    ListTile(
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.infoContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            '${item.quantity}×',
                            style: const TextStyle(
                              color: AppColors.info,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        item.nameSnapshot,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${MoneyFormatter.formatPen(item.unitPriceMinor)} c/u',
                      ),
                      trailing: Text(
                        MoneyFormatter.formatPen(item.subtotalMinor),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'Total calculado',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    trailing: Text(
                      MoneyFormatter.formatPen(order.totalMinor),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const MotionEntrance(
            index: 3,
            child: SectionHeader(title: 'Estado de cobro'),
          ),
          const SizedBox(height: 8),
          MotionEntrance(
            index: 4,
            child: TactileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.shieldCheck,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          order.payment.providerLabel,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Referencia: ${order.payment.reference}'),
                  if (order.payment.reconciliationNote != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        order.payment.reconciliationNote!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                  if (order.payment.state == PaymentState.manualReview ||
                      order.payment.state == PaymentState.pending) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (order.payment.state == PaymentState.pending)
                          FilledButton.tonalIcon(
                            onPressed: () {
                              final res = ref
                                  .read(ordersProvider.notifier)
                                  .simulateProviderVerification(
                                    orderId: order.id,
                                    providerAmount: order.totalMoney,
                                    providerReference: order.payment.reference,
                                    providerStatus: 'paid',
                                  );
                              final msg = res.fold(
                                onSuccess: (_) =>
                                    'Pago verificado por proveedor sandbox (DEMO).',
                                onFailure: (e) => e.userMessage,
                              );
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(msg)));
                            },
                            icon: const Icon(LucideIcons.badgeCheck, size: 17),
                            label: const Text('Simular pago OK (Sandbox)'),
                          ),
                        if (order.payment.state == PaymentState.pending)
                          OutlinedButton.icon(
                            onPressed: () {
                              final res = ref
                                  .read(ordersProvider.notifier)
                                  .simulateProviderVerification(
                                    orderId: order.id,
                                    providerAmount:
                                        order.totalMoney -
                                        order.items.first.unitPrice,
                                    providerReference: order.payment.reference,
                                    providerStatus: 'paid',
                                  );
                              final msg = res.fold(
                                onSuccess: (_) =>
                                    'Discrepancia de monto detectada -> enviado a revisión manual.',
                                onFailure: (e) => e.userMessage,
                              );
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(msg)));
                            },
                            icon: const Icon(
                              LucideIcons.triangleAlert,
                              size: 17,
                            ),
                            label: const Text('Simular monto distinto'),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => _confirmManualReconciliation(
                            context,
                            ref,
                            order.id,
                          ),
                          icon: const Icon(
                            LucideIcons.clipboardCheck,
                            size: 17,
                          ),
                          label: const Text('Conciliar manualmente (auditado)'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (nextStates.isNotEmpty) ...[
            const SizedBox(height: 18),
            const MotionEntrance(
              index: 5,
              child: SectionHeader(title: 'Transiciones permitidas'),
            ),
            const SizedBox(height: 8),
            MotionEntrance(
              index: 6,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final next in nextStates)
                    FilledButton.tonalIcon(
                      onPressed: () {
                        ref
                            .read(ordersProvider.notifier)
                            .transitionOrder(order.id, next);
                      },
                      icon: const Icon(LucideIcons.arrowRight, size: 16),
                      label: Text('Pasar a ${next.displayLabel}'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderProgressStrip extends StatelessWidget {
  const _OrderProgressStrip({required this.currentState});

  final OrderState currentState;

  static const _steps = [
    (OrderState.confirmed, 'Confirm.'),
    (OrderState.paid, 'Pagado'),
    (OrderState.preparing, 'Prep.'),
    (OrderState.ready, 'Listo'),
    (OrderState.fulfilled, 'Entreg.'),
  ];

  int get _activeIndex => switch (currentState) {
    OrderState.draft => -1,
    OrderState.confirmed || OrderState.awaitingPayment => 0,
    OrderState.paid => 1,
    OrderState.preparing => 2,
    OrderState.ready => 3,
    OrderState.fulfilled => 4,
    OrderState.canceled => -1,
  };

  @override
  Widget build(BuildContext context) {
    if (currentState == OrderState.canceled) {
      return const StatusBadge(
        label: 'Pedido cancelado',
        icon: LucideIcons.circleX,
        tone: BadgeTone.danger,
      );
    }

    final activeIdx = _activeIndex;
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: MotionTokens.medium,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= activeIdx
                        ? AppColors.success
                        : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _steps[i].$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    fontWeight: i <= activeIdx
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: i <= activeIdx
                        ? AppColors.success
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (i < _steps.length - 1) const SizedBox(width: 6),
        ],
      ],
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
