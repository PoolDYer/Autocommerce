import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/domain/money.dart';
import '../../../core/errors/money_formatter.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/product_photo.dart';
import '../../catalog/application/catalog_controller.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../payments/domain/payment_models.dart';
import '../application/orders_controller.dart';
import '../domain/order_models.dart';

enum _Filter { all, pending, delivery, pickup }

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  _Filter _filter = _Filter.all;
  double _filterDirection = 1;

  void _selectFilter(_Filter next) {
    if (next == _filter) return;
    HapticFeedback.selectionClick();
    setState(() {
      _filterDirection = next.index > _filter.index ? 1 : -1;
      _filter = next;
    });
  }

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

    final isDemo = ref.read(appConfigProvider).isDemoMode;
    final input =
        await showDialog<
          ({
            String customerName,
            String customerPhone,
            String fulfillmentType,
            String deliveryAddress,
            String notes,
            List<({CatalogProduct product, int quantity})> lines,
          })
        >(
          context: context,
          builder: (_) =>
              _CreateOrderDialog(products: availableProducts, isDemo: isDemo),
        );

    if (input == null || !context.mounted) {
      return;
    }

    final outcome = await ref
        .read(ordersProvider.notifier)
        .createMultiItemOrder(
          customerName: input.customerName,
          customerPhone: input.customerPhone.isEmpty
              ? null
              : input.customerPhone,
          fulfillmentType: input.fulfillmentType,
          deliveryAddress: input.deliveryAddress.isEmpty
              ? null
              : input.deliveryAddress,
          notes: input.notes,
          lines: input.lines,
        );
    if (!context.mounted) return;

    if (outcome.isSuccess && _filter != _Filter.all) {
      setState(() => _filter = _Filter.all);
    }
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
  Widget build(BuildContext context) {
    final all = ref.watch(ordersProvider);
    final orders = switch (_filter) {
      _Filter.all => all,
      _Filter.pending =>
        all
            .where(
              (order) =>
                  order.payment.state == PaymentState.pending ||
                  order.payment.state == PaymentState.manualReview,
            )
            .toList(),
      _Filter.delivery || _Filter.pickup =>
        all
            .where(
              (order) =>
                  order.fulfillmentType.toLowerCase().contains('delivery') ==
                  (_filter == _Filter.delivery),
            )
            .toList(),
    };
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pedidos', style: theme.textTheme.headlineSmall),
            MotionValue(
              '${all.length} en total',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const StadiumBorder(),
              ),

              onPressed: () => _openCreateOrderDialog(context, ref),
              icon: const Icon(LucideIcons.plus, size: 19),
              label: const Text('Nuevo pedido'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          FilterRow(
            children: [
              for (final entry in const {
                _Filter.all: 'Todos',
                _Filter.pending: 'Por cobrar',
                _Filter.delivery: 'Delivery',
                _Filter.pickup: 'Recojo',
              }.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: entry.key == _filter,
                  onSelected: (_) => _selectFilter(entry.key),
                ),
            ],
          ),
          Expanded(
            child: MotionContentSwitch(
              switchKey: (_filter, orders.isEmpty),
              direction: _filterDirection,
              child: orders.isEmpty
                  ? StateFeedbackView(
                      kind: ViewStateKind.empty,
                      title: all.isEmpty
                          ? 'Aún no hay pedidos'
                          : 'Sin pedidos con este filtro',
                      onAction: all.isEmpty
                          ? null
                          : () => _selectFilter(_Filter.all),
                      actionLabel: 'Ver todos',
                      description:
                          'Los pedidos armados desde WhatsApp o manualmente aparecerán aquí.',
                    )
                  : ListView.separated(
                      key: ValueKey(_filter),
                      cacheExtent: 480,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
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
                          key: ValueKey(order.id),
                          index: index,
                          child: TactileCard(
                            onTap: () =>
                                context.push(AppRoutes.orderDetail(order.id)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      order.code,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: theme.colorScheme.primary,
                                          ),
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      fit: FlexFit.tight,
                                      flex: 2,
                                      child: Text(
                                        order.updatedAtLabel,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.sizeOf(context).width *
                                            .3,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          MoneyFormatter.formatPen(
                                            order.totalMinor,
                                          ),
                                          style: theme.textTheme.titleLarge,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 13),
                                Row(
                                  children: [
                                    Hero(
                                      tag: 'order-photo-${order.id}',
                                      child: ProductPhoto(
                                        id: order.items.firstOrNull?.productId,
                                        size: 58,
                                      ),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            order.customerName.replaceFirst(
                                              RegExp(r' \(DEMO\)$'),
                                              '',
                                            ),
                                            style: theme.textTheme.titleMedium,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(
                                                order.fulfillmentType
                                                        .toLowerCase()
                                                        .contains('delivery')
                                                    ? LucideIcons.bike
                                                    : LucideIcons.store,
                                                size: 14,
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  '${order.fulfillmentType} · ${order.items.fold<int>(0, (n, item) => n + item.quantity)} uds.',
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: theme
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      LucideIcons.chevronRight,
                                      size: 17,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateOrderDialog extends StatefulWidget {
  const _CreateOrderDialog({required this.products, required this.isDemo});

  final List<CatalogProduct> products;
  final bool isDemo;

  @override
  State<_CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<_CreateOrderDialog> {
  final _customerController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  late CatalogProduct _selectedProduct;
  String _fulfillmentType = 'Recojo en tienda';
  int _quantity = 1;
  final List<({CatalogProduct product, int quantity})> _cart = [];
  String? _customerError;

  @override
  void initState() {
    super.initState();
    _selectedProduct = widget.products.first;
  }

  @override
  void dispose() {
    _customerController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<({CatalogProduct product, int quantity})> get _effectiveLines =>
      _cart.isEmpty
      ? [(product: _selectedProduct, quantity: _quantity)]
      : _cart;

  Money get _total => _effectiveLines.fold<Money>(
    Money.zeroPen,
    (sum, line) =>
        sum +
        Money.pen(line.product.priceMinor).multiplyByQuantity(line.quantity),
  );

  void _addCurrentToCart() {
    setState(() {
      final idx = _cart.indexWhere((e) => e.product.id == _selectedProduct.id);
      if (idx >= 0) {
        _cart[idx] = (
          product: _selectedProduct,
          quantity: (_cart[idx].quantity + _quantity).clamp(1, 50),
        );
      } else {
        _cart.add((product: _selectedProduct, quantity: _quantity));
      }
      _quantity = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDelivery = _fulfillmentType.toLowerCase().contains('delivery');

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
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
                labelText: widget.isDemo
                    ? 'Cliente (DEMO)'
                    : 'Nombre del cliente',
                prefixIcon: const Icon(LucideIcons.user, size: 18),
                errorText: _customerError,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Teléfono / WhatsApp (opcional)',
                prefixIcon: Icon(LucideIcons.phone, size: 18),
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
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(child: Text('Cantidad')),
                IconButton(
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity--)
                      : null,
                  icon: const Icon(LucideIcons.circleMinus, size: 20),
                ),
                MotionValue(
                  '$_quantity',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                IconButton(
                  onPressed: _quantity < 20
                      ? () => setState(() => _quantity++)
                      : null,
                  icon: const Icon(LucideIcons.circlePlus, size: 20),
                ),
                TextButton.icon(
                  onPressed: _addCurrentToCart,
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('Añadir'),
                ),
              ],
            ),
            if (_cart.isNotEmpty) ...[
              const Divider(),
              for (var i = 0; i < _cart.length; i++)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_cart[i].quantity}× ${_cart[i].product.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Quitar producto',
                      icon: const Icon(LucideIcons.x, size: 16),
                      onPressed: () => setState(() => _cart.removeAt(i)),
                    ),
                  ],
                ),
              const Divider(),
            ],
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _fulfillmentType,
              decoration: const InputDecoration(labelText: 'Entrega'),
              items: const [
                DropdownMenuItem(
                  value: 'Recojo en tienda',
                  child: Text('Recojo en tienda'),
                ),
                DropdownMenuItem(
                  value: 'Delivery local',
                  child: Text('Delivery local'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _fulfillmentType = value);
                }
              },
            ),
            if (isDelivery) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Dirección de entrega',
                  prefixIcon: Icon(LucideIcons.mapPin, size: 18),
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notas del pedido (opcional)',
              ),
            ),
            const SizedBox(height: 12),
            StatusBadge(
              label: 'Total ${_total.format()}',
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
              customerPhone: _phoneController.text.trim(),
              fulfillmentType: _fulfillmentType,
              deliveryAddress: _addressController.text.trim(),
              notes: _notesController.text.trim(),
              lines: _effectiveLines,
            ));
          },
          child: const Text('Crear pedido'),
        ),
      ],
    );
  }
}
