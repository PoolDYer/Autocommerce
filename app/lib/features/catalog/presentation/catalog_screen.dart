import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/money_formatter.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/fake_catalog_repository.dart';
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

    if (catalog.activeProductCount >=
        CatalogController.freePlanMaxActiveProducts) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Límite del plan Gratis alcanzado (20 productos activos). Desactiva uno o revisa tu plan.',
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

    final added = ref
        .read(catalogProvider.notifier)
        .addDemoProduct(
          name: result.name,
          priceMinor: result.priceMinor,
          categoryId: result.categoryId,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'Producto agregado al catálogo DEMO.'
              : 'No se pudo agregar: verifica los datos o el límite de 20 productos activos.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final products = catalog.filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: StatusBadge(
                label: '${catalog.activeProductCount}/20 activos',
                icon: Icons.inventory_2_outlined,
                tone: BadgeTone.info,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDemoProductDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Producto'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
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
                        'Agrega productos con precios en soles (céntimos) para que el asistente responda con datos reales.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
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
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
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
                                  const SizedBox(width: 12),
                                  Text(
                                    MoneyFormatter.formatPen(
                                      product.priceMinor,
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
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
                                        ? Icons.check_circle_outline
                                        : Icons.pause_circle_outline,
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
                                      final updated = ref
                                          .read(catalogProvider.notifier)
                                          .toggleAvailability(product.id);
                                      if (!updated && context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Límite del plan Gratis alcanzado (20 productos activos).',
                                            ),
                                          ),
                                        );
                                      }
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
