import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/money_formatter.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/product_photo.dart';
import '../application/catalog_controller.dart';
import '../domain/catalog_models.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  Future<void> _showProductDialog(
    BuildContext context,
    WidgetRef ref, {
    CatalogProduct? existing,
  }) async {
    final catalog = ref.read(catalogProvider);
    final isDemo = ref.read(appConfigProvider).isDemoMode;
    if (catalog.categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Crea primero una categoría para agregar productos.'),
        ),
      );
      return;
    }

    if (existing == null && !catalog.canAddActiveProduct) {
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

    final result = await showDialog<_ProductFormInput>(
      context: context,
      builder: (_) => _ProductFormDialog(
        categories: catalog.categories,
        existing: existing,
        isDemo: isDemo,
      ),
    );

    if (result == null || !context.mounted) {
      return;
    }

    String? uploadedImageUrl = existing?.imageUrl;
    if (result.imageBytes != null && result.imageName != null) {
      final uploadRes = await ref
          .read(catalogProvider.notifier)
          .uploadProductImage(
            fileName: result.imageName!,
            bytes: result.imageBytes!,
            contentType: result.imageContentType ?? 'image/jpeg',
          );
      uploadRes.fold(
        onSuccess: (url) => uploadedImageUrl = url,
        onFailure: (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(e.userMessage)));
          }
        },
      );
    }

    if (!context.mounted) return;

    if (existing != null) {
      final outcome = await ref
          .read(catalogProvider.notifier)
          .updateProduct(
            existing: existing,
            name: result.name,
            description: result.description,
            priceMinor: result.priceMinor,
            categoryId: result.categoryId,
            imageUrl: uploadedImageUrl,
          );
      if (!context.mounted) return;
      final message = outcome.fold(
        onSuccess: (_) => 'Producto actualizado.',
        onFailure: (error) => error.userMessage,
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    final outcome = ref
        .read(catalogProvider.notifier)
        .addDemoProduct(
          name: result.name,
          description: result.description,
          priceMinor: result.priceMinor,
          categoryId: result.categoryId,
          imageUrl: uploadedImageUrl,
        );

    final message = outcome.fold(
      onSuccess: (_) => isDemo
          ? 'Producto agregado al catálogo DEMO.'
          : 'Producto agregado al catálogo.',
      onFailure: (error) => error.userMessage,
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    WidgetRef ref,
    CatalogProduct product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
          '¿Seguro que deseas quitar "${product.name}" del catálogo activo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final res = await ref
        .read(catalogProvider.notifier)
        .deleteProduct(product.id);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (_) => 'Producto eliminado.',
      onFailure: (e) => e.userMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showCategoriesSheet(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => Consumer(
        builder: (context, sheetRef, _) {
          final cats = sheetRef.watch(catalogProvider).categories;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                18 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Categorías del catálogo',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nueva categoría',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final res = await sheetRef
                              .read(catalogProvider.notifier)
                              .createCategory(nameController.text);
                          res.fold(
                            onSuccess: (_) => nameController.clear(),
                            onFailure: (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.userMessage)),
                                );
                              }
                            },
                          );
                        },
                        child: const Text('Agregar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final cat in cats)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(cat.name),
                      trailing: IconButton(
                        tooltip: 'Eliminar categoría',
                        icon: const Icon(LucideIcons.trash2, size: 18),
                        onPressed: () async {
                          final res = await sheetRef
                              .read(catalogProvider.notifier)
                              .deleteCategory(cat.id);
                          res.fold(
                            onSuccess: (_) {},
                            onFailure: (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.userMessage)),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final products = catalog.filteredProducts;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Catálogo', style: theme.textTheme.headlineSmall),
            MotionValue(
              '${catalog.activeProductCount}/${catalog.maxActiveProducts} activos',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Gestionar categorías',
            onPressed: () => _showCategoriesSheet(context, ref),
            icon: const Icon(LucideIcons.folderPlus, size: 20),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const StadiumBorder(),
              ),
              onPressed: () => _showProductDialog(context, ref),
              icon: const Icon(LucideIcons.plus, size: 19),
              label: const Text('Producto'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          FilterRow(
            children: [
              FilterChip(
                label: const Text('Todos'),
                selected: catalog.selectedCategoryId == null,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  ref.read(catalogProvider.notifier).selectCategory(null);
                },
              ),
              for (final category in catalog.categories) ...[
                FilterChip(
                  label: Text(category.name),
                  selected: catalog.selectedCategoryId == category.id,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(catalogProvider.notifier)
                        .selectCategory(category.id);
                  },
                ),
              ],
            ],
          ),
          Expanded(
            child: MotionContentSwitch(
              switchKey: (catalog.selectedCategoryId, products.isEmpty),
              child: products.isEmpty
                  ? const StateFeedbackView(
                      kind: ViewStateKind.empty,
                      title: 'Sin productos en esta categoría',
                      description:
                          'Agrega un producto para que el asistente pueda cotizarlo.',
                    )
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(catalogProvider.notifier).refresh(),
                      child: ListView.separated(
                        key: ValueKey(catalog.selectedCategoryId),
                        cacheExtent: 480,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: products.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final product = products[index];

                          return MotionEntrance(
                            key: ValueKey(product.id),
                            index: index,
                            child: TactileCard(
                              padding: const EdgeInsets.fromLTRB(13, 13, 13, 7),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ProductPhoto(
                                        id: product.id,
                                        imageUrl: product.imageUrl,
                                        size:
                                            MediaQuery.sizeOf(context).width <
                                                360
                                            ? 76
                                            : 96,
                                        available: product.available,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              product.name,
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              MoneyFormatter.formatPen(
                                                product.priceMinor,
                                              ),
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .primary,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: 'Opciones de producto',
                                        onSelected: (action) {
                                          if (action == 'edit') {
                                            _showProductDialog(
                                              context,
                                              ref,
                                              existing: product,
                                            );
                                          } else if (action == 'delete') {
                                            _confirmDeleteProduct(
                                              context,
                                              ref,
                                              product,
                                            );
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Editar'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Eliminar'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (product.description.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      product.description,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  const Divider(),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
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
                                            if (product.variants.isNotEmpty)
                                              Text(
                                                '${product.variants.length} variantes',
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                          ],
                                        ),
                                      ),
                                      Semantics(
                                        label:
                                            'Disponibilidad de ${product.name}',
                                        child: Switch(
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
          ),
        ],
      ),
    );
  }
}

class _ProductFormInput {
  const _ProductFormInput({
    required this.name,
    required this.description,
    required this.priceMinor,
    required this.categoryId,
    this.imageBytes,
    this.imageName,
    this.imageContentType,
  });

  final String name;
  final String description;
  final int priceMinor;
  final String categoryId;
  final List<int>? imageBytes;
  final String? imageName;
  final String? imageContentType;
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({
    required this.categories,
    required this.isDemo,
    this.existing,
  });

  final List<ProductCategory> categories;
  final bool isDemo;
  final CatalogProduct? existing;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _priceController;
  late String _selectedCategoryId;
  String? _nameError;
  String? _priceError;
  List<int>? _pickedBytes;
  String? _pickedName;
  String? _pickedMime;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _descController = TextEditingController(text: e?.description ?? '');
    _priceController = TextEditingController(
      text: e == null
          ? ''
          : (widget.isDemo
                ? '${e.priceMinor}'
                : (e.priceMinor / 100).toStringAsFixed(2)),
    );
    _selectedCategoryId =
        e != null && widget.categories.any((c) => c.id == e.categoryId)
        ? e.categoryId
        : widget.categories.first.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 82,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedName = picked.name;
        _pickedMime = picked.mimeType ?? 'image/jpeg';
      });
    } on Exception {
      // Ignora si el dispositivo no soporta galería (ej. test headless)
    }
  }

  int? _parsePriceMinor(String raw) {
    final trimmed = raw.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) return null;
    if (widget.isDemo) {
      return int.tryParse(trimmed);
    }
    final soles = double.tryParse(trimmed);
    if (soles == null || soles < 0) return null;
    return (soles * 100).round();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final priceMinor = _parsePriceMinor(_priceController.text);

    setState(() {
      _nameError = name.isEmpty ? 'Ingresa el nombre del producto.' : null;
      _priceError = (priceMinor == null || priceMinor < 0)
          ? (widget.isDemo
                ? 'Ingresa un entero en céntimos (ej. 1500).'
                : 'Ingresa un precio válido en Soles (ej. 15.00).')
          : null;
    });

    if (_nameError != null || _priceError != null || priceMinor == null) {
      return;
    }

    Navigator.of(context).pop(
      _ProductFormInput(
        name: name,
        description: _descController.text.trim(),
        priceMinor: priceMinor,
        categoryId: _selectedCategoryId,
        imageBytes: _pickedBytes,
        imageName: _pickedName,
        imageContentType: _pickedMime,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(
        isEdit
            ? 'Editar producto'
            : (widget.isDemo ? 'Nuevo producto (DEMO)' : 'Nuevo producto'),
      ),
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
            controller: _descController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Descripción (opcional)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _priceController,
            keyboardType: widget.isDemo
                ? TextInputType.number
                : const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_priceError != null) {
                setState(() => _priceError = null);
              }
            },
            decoration: InputDecoration(
              labelText: widget.isDemo
                  ? 'Precio en céntimos'
                  : 'Precio (S/ PEN)',
              helperText: widget.isDemo
                  ? '1500 equivale a S/ 15.00'
                  : 'Ejemplo: 15.50',
              errorText: _priceError,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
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
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickPhoto,
            icon: const Icon(LucideIcons.imagePlus, size: 18),
            label: Text(
              _pickedName == null ? 'Adjuntar foto' : 'Foto: $_pickedName',
              overflow: TextOverflow.ellipsis,
            ),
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
