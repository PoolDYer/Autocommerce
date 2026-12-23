import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/domain/money.dart';
import '../../../core/errors/money_formatter.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../catalog/application/catalog_controller.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../payments/domain/payment_models.dart';
import '../application/orders_controller.dart';
import '../domain/order_models.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  Future<void> _openCreateOrderDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final availableProducts = ref
        .read(catalogProvider)
        .products
        .where((p) => p.available)
        .toList();

    if (availableProducts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay productos disponibles en el catálogo.'),
        ),
      );
      return;
    }

    final input =
        await showDialog<
          ({
            String customerName,
            String fulfillmentType,
            CatalogProduct product,
            int quantity,
          })
        >(
          context: context,
          builder: (_) => _CreateOrderDialog(products: availableProducts),
        );

    if (input == null || !context.mounted) {
      return;
    }

    final outcome = ref
        .read(ordersProvider.notifier)
        .createOrder(
          customerName: input.customerName,
          fulfillmentType: input.fulfillmentType,
          product: input.product,
          quantity: input.quantity,
        );

    final message = outcome.fold(
      onSuccess: (order) =>
          'Pedido ${order.code} creado (${order.totalMoney.format()}).',
      onFailure: (error) => error.userMessage,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: StatusBadge(
                label: '${orders.length} registrados',
                icon: LucideIcons.receiptText,
                tone: BadgeTone.info,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateOrderDialog(context, ref),
        icon: const Icon(LucideIcons.plus, size: 19),
        label: const Text('Nuevo pedido'),
      ),
      body: orders.isEmpty
          ? const StateFeedbackView(
              kind: ViewStateKind.empty,
              title: 'Aún no hay pedidos',
              description:
                  'Los pedidos armados desde WhatsApp o manualmente aparecerán aquí.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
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

                return MotionEntrance(
                  index: index,
                  child: TactileCard(
                    onTap: () => context.push(AppRoutes.orderDetail(order.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.infoContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                order.code,
                                style: const TextStyle(
                                  color: AppColors.info,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                order.customerName,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              MoneyFormatter.formatPen(order.totalMinor),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              order.fulfillmentType.toLowerCase().contains(
                                    'delivery',
                                  )
                                  ? LucideIcons.bike
                                  : LucideIcons.store,
                              size: 14,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${order.fulfillmentType} · ${order.items.length} ítem(s) · ${order.updatedAtLabel}',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge(
                              label: order.state.displayLabel,
                              icon: LucideIcons.packageCheck,
                              tone: orderTone,
                            ),
                            StatusBadge(
                              label: order.payment.state.displayLabel,
                              icon: LucideIcons.creditCard,
                              tone: paymentTone,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CreateOrderDialog extends StatefulWidget {
  const _CreateOrderDialog({required this.products});

  final List<CatalogProduct> products;

  @override
  State<_CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<_CreateOrderDialog> {
  final _customerController = TextEditingController();
  late CatalogProduct _selectedProduct;
  String _fulfillmentType = 'Recojo en tienda';
  int _quantity = 1;
  String? _customerError;

  @override
  void initState() {
    super.initState();
    _selectedProduct = widget.products.first;
  }

  @override
  void dispose() {
    _customerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = Money.pen(
      _selectedProduct.priceMinor,
    ).multiplyByQuantity(_quantity);

    return AlertDialog(
      title: const Text('Nuevo pedido manual'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _customerController,
              onChanged: (_) {
                if (_customerError != null) {
                  setState(() => _customerError = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Cliente (DEMO)',
                prefixIcon: const Icon(LucideIcons.user, size: 18),
                errorText: _customerError,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CatalogProduct>(
              initialValue: _selectedProduct,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Producto'),
              items: [
                for (final p in widget.products)
                  DropdownMenuItem(
                    value: p,
                    child: Text(
                      '${p.name} (${MoneyFormatter.formatPen(p.priceMinor)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedProduct = value);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Cantidad:'),
                const Spacer(),
                IconButton(
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity--)
                      : null,
                  icon: const Icon(LucideIcons.circleMinus, size: 20),
                ),
                Text(
                  '$_quantity',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                IconButton(
                  onPressed: _quantity < 20
                      ? () => setState(() => _quantity++)
                      : null,
                  icon: const Icon(LucideIcons.circlePlus, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _fulfillmentType,
              decoration: const InputDecoration(labelText: 'Entrega'),
              items: const [
                DropdownMenuItem(
                  value: 'Recojo en tienda',
                  child: Text('Recojo en tienda'),
                ),
                DropdownMenuItem(
                  value: 'Delivery Ayacucho Centro',
                  child: Text('Delivery Ayacucho Centro'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _fulfillmentType = value);
                }
              },
            ),
            const SizedBox(height: 12),
            StatusBadge(
              label: 'Total calculado (snapshot): ${total.format()}',
              icon: LucideIcons.calculator,
              tone: BadgeTone.info,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final name = _customerController.text.trim();
            if (name.isEmpty) {
              setState(() => _customerError = 'Ingresa el nombre del cliente.');
              return;
            }
            Navigator.of(context).pop((
              customerName: name,
              fulfillmentType: _fulfillmentType,
              product: _selectedProduct,
              quantity: _quantity,
            ));
          },
          child: const Text('Crear pedido'),
        ),
      ],
    );
  }
}
