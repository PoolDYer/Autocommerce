import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../payments/domain/payment_models.dart';
import '../data/fake_order_repository.dart';
import '../domain/order_models.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pedidos')),
      body: orders.isEmpty
          ? const StateFeedbackView(
              kind: ViewStateKind.empty,
              title: 'Aún no hay pedidos',
              description:
                  'Los pedidos armados desde WhatsApp o manualmente aparecerán aquí.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final order = orders[index];
                final paymentTone = switch (order.payment.state) {
                  PaymentState.verified => BadgeTone.success,
                  PaymentState.reconciledManually => BadgeTone.info,
                  PaymentState.manualReview ||
                  PaymentState.pending => BadgeTone.warning,
                  PaymentState.expired ||
                  PaymentState.failed ||
                  PaymentState.refunded => BadgeTone.danger,
                };

                final orderTone = switch (order.state) {
                  OrderState.paid ||
                  OrderState.ready ||
                  OrderState.fulfilled => BadgeTone.success,
                  OrderState.awaitingPayment ||
                  OrderState.draft => BadgeTone.warning,
                  OrderState.canceled => BadgeTone.danger,
                  OrderState.confirmed ||
                  OrderState.preparing => BadgeTone.info,
                };

                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push(AppRoutes.orderDetail(order.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                order.code,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  order.customerName,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                              Text(
                                MoneyFormatter.formatPen(order.totalMinor),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${order.fulfillmentType} · ${order.updatedAtLabel}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              StatusBadge(
                                label: order.state.displayLabel,
                                icon: Icons.receipt_long_outlined,
                                tone: orderTone,
                              ),
                              StatusBadge(
                                label: order.payment.state.displayLabel,
                                icon: Icons.payments_outlined,
                                tone: paymentTone,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
