import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../application/catalog_controller.dart';
import '../domain/catalog_models.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  Future<void> _showAddDemoProductDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final catalog = ref.read(catalogProvider);
    if (catalog.categories.isEmpty) {
      return;
    }

    if (!catalog.canAddActiveProduct) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Límite del plan ${catalog.quotaPolicy.tier.displayLabel} alcanzado '
            '(${catalog.maxActiveProducts} productos activos). Desactiva uno o revisa tu plan.',
          ),
        ),
      );
      return;
    }

    final result = await showDialog<_NewDemoProductInput>(
      context: context,
      builder: (_) => _AddDemoProductDialog(categories: catalog.categories),
    );

    if (result == null || !context.mounted) {
      return;
    }

    final outcome = ref
        .read(catalogProvider.notifier)
        .addDemoProduct(
          name: result.name,
          priceMinor: result.priceMinor,
          categoryId: result.categoryId,
        );

    final message = outcome.fold(
      onSuccess: (_) => 'Producto agregado al catálogo DEMO.',
      onFailure: (error) => error.userMessage,
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  IconData _categoryIcon(String categoryId) => switch (categoryId) {
    'cat-burgers' => LucideIcons.utensils,
    'cat-dishes' => LucideIcons.flame,
    'cat-drinks' => LucideIcons.cupSoda,
    _ => LucideIcons.package,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final products = catalog.filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: StatusBadge(
                label:
                    '${catalog.activeProductCount}/${catalog.maxActiveProducts} activos',
                icon: LucideIcons.package,
                tone: BadgeTone.info,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDemoProductDialog(context, ref),
        icon: const Icon(LucideIcons.plus, size: 19),
        label: const Text('Producto'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                FilterChip(
                  label: const Text('Todos'),
                  selected: catalog.selectedCategoryId == null,
                  onSelected: (_) =>
                      ref.read(catalogProvider.notifier).selectCategory(null),
                ),
                const SizedBox(width: 8),
                for (final category in catalog.categories) ...[
                  FilterChip(
                    label: Text(category.name),
                    selected: catalog.selectedCategoryId == category.id,
                    onSelected: (_) => ref
                        .read(catalogProvider.notifier)
                        .selectCategory(category.id),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? const StateFeedbackView(
                    kind: ViewStateKind.empty,
                    title: 'Sin productos en esta categoría',
                    description:
                        'Agrega un producto para que el asistente pueda cotizarlo.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return MotionEntrance(
                        index: index,
                        child: TactileCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: product.available
                                          ? AppColors.infoContainer
                                          : Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      _categoryIcon(product.categoryId),
                                      size: 21,
                                      color: product.available
                                          ? AppColors.info
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          product.description,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.successContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      MoneyFormatter.formatPen(
                                        product.priceMinor,
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  StatusBadge(
                                    label: product.available
                                        ? 'Disponible'
                                        : 'Agotado',
                                    icon: product.available
                                        ? LucideIcons.circleCheck
                                        : LucideIcons.circlePause,
                                    tone: product.available
                                        ? BadgeTone.success
                                        : BadgeTone.warning,
                                  ),
                                  if (product.variants.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        '${product.variants.length} variantes',
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  Switch(
                                    value: product.available,
                                    onChanged: (_) {
                                      final outcome = ref
                                          .read(catalogProvider.notifier)
                                          .toggleAvailability(product.id);
                                      outcome.fold(
                                        onSuccess: (_) {},
                                        onFailure: (error) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  error.userMessage,
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                      );
                                    },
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
        ],
      ),
    );
  }
}

class _NewDemoProductInput {
  const _NewDemoProductInput({
    required this.name,
    required this.priceMinor,
    required this.categoryId,
  });

  final String name;
  final int priceMinor;
  final String categoryId;
}

class _AddDemoProductDialog extends StatefulWidget {
  const _AddDemoProductDialog({required this.categories});

  final List<ProductCategory> categories;

  @override
  State<_AddDemoProductDialog> createState() => _AddDemoProductDialogState();
}

class _AddDemoProductDialogState extends State<_AddDemoProductDialog> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  late String _selectedCategoryId;
  String? _nameError;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.categories.first.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final priceMinor = int.tryParse(_priceController.text.trim());

    setState(() {
      _nameError = name.isEmpty ? 'Ingresa el nombre del producto.' : null;
      _priceError = (priceMinor == null || priceMinor < 0)
          ? 'Ingresa un entero en céntimos (ej. 1500).'
          : null;
    });

    if (_nameError != null || _priceError != null || priceMinor == null) {
      return;
    }

    Navigator.of(context).pop(
      _NewDemoProductInput(
        name: name,
        priceMinor: priceMinor,
        categoryId: _selectedCategoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo producto (DEMO)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            onChanged: (_) {
              if (_nameError != null) {
                setState(() => _nameError = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'Nombre',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_priceError != null) {
                setState(() => _priceError = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'Precio en céntimos (ej. 1500 = S/ 15.00)',
              errorText: _priceError,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategoryId,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: [
              for (final cat in widget.categories)
                DropdownMenuItem(value: cat.id, child: Text(cat.name)),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedCategoryId = value);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}
