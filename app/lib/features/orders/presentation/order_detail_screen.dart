import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/money_formatter.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/product_photo.dart';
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
    final order = ref.watch(
      ordersProvider.select(
        (orders) => orders.where((o) => o.id == orderId).firstOrNull,
      ),
    );

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle de pedido')),
        body: const StateFeedbackView(
          kind: ViewStateKind.empty,
          title: 'Pedido no encontrado',
          description: 'No se encontró el pedido solicitado en los datos DEMO.',
        ),
      );
    }

    final nextStates = order.state.allowedNextStates;

    return Scaffold(
      appBar: AppBar(title: Text('Pedido ${order.code}')),
      body: ListView(
        cacheExtent: 480,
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
                        tone: switch (order.payment.state) {
                          PaymentState.verified => BadgeTone.success,
                          PaymentState.reconciledManually => BadgeTone.info,
                          PaymentState.pending ||
                          PaymentState.manualReview => BadgeTone.warning,
                          _ => BadgeTone.danger,
                        },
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
            child: SectionHeader(title: 'Productos del pedido'),
          ),
          const SizedBox(height: 8),
          MotionEntrance(
            index: 2,
            child: Card(
              child: Column(
                children: [
                  for (var idx = 0; idx < order.items.length; idx++) ...[
                    ListTile(
                      leading: idx == 0
                          ? Hero(
                              tag: 'order-photo-${order.id}',
                              child: ProductPhoto(
                                id: order.items[idx].productId,
                                size: 42,
                              ),
                            )
                          : ProductPhoto(
                              id: order.items[idx].productId,
                              size: 42,
                            ),
                      title: Text(
                        '${order.items[idx].quantity} × ${order.items[idx].nameSnapshot}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${MoneyFormatter.formatPen(order.items[idx].unitPriceMinor)} c/u',
                      ),
                      trailing: Text(
                        MoneyFormatter.formatPen(
                          order.items[idx].subtotalMinor,
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'Total',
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
                      Icon(
                        LucideIcons.shieldCheck,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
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
                        if (ref.watch(appConfigProvider).isDemoMode &&
                            order.payment.state == PaymentState.pending)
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
                            label: const Text('Simular pago correcto'),
                          ),
                        if (ref.watch(appConfigProvider).isDemoMode &&
                            order.payment.state == PaymentState.pending)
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
                        if (!ref.watch(appConfigProvider).isDemoMode &&
                            order.payment.state == PaymentState.pending) ...[
                          FilledButton.tonalIcon(
                            onPressed: () async {
                              final res = await ref
                                  .read(ordersProvider.notifier)
                                  .createRemotePaymentOrder(order);
                              if (!context.mounted) return;
                              final msg = res.fold(
                                onSuccess: (p) =>
                                    'Orden de cobro generada: ${p.reference}',
                                onFailure: (e) => e.userMessage,
                              );
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(msg)));
                            },
                            icon: const Icon(LucideIcons.link, size: 17),
                            label: const Text('Generar cobro Culqi'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await ref
                                  .read(ordersProvider.notifier)
                                  .checkRemotePaymentStatus(order);
                              if (!context.mounted) return;
                              final msg = res.fold(
                                onSuccess: (st) =>
                                    'Estado oficial en Culqi: ${st.displayLabel}',
                                onFailure: (e) => e.userMessage,
                              );
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(msg)));
                            },
                            icon: const Icon(LucideIcons.refreshCw, size: 17),
                            label: const Text('Verificar pago'),
                          ),
                        ],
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
                          label: const Text('Conciliar manualmente'),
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
              child: SectionHeader(title: 'Actualizar pedido'),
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
                        HapticFeedback.mediumImpact();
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
    final reduced = MediaQuery.disableAnimationsOf(context);

    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: reduced ? Duration.zero : MotionTokens.medium,
                  curve: MotionTokens.emphasizedDecelerate,
                  height: i == activeIdx ? 8 : 6,
                  decoration: BoxDecoration(
                    color: i <= activeIdx
                        ? scheme.primary
                        : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: i == activeIdx
                        ? [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.40),
                              blurRadius: 8,
                            ),
                          ]
                        : const [],
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedDefaultTextStyle(
                  duration: reduced ? Duration.zero : MotionTokens.fast,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    fontSize: 10.5,
                    fontWeight: i <= activeIdx
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: i <= activeIdx
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  child: Text(
                    _steps[i].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
      scrollable: true,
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
