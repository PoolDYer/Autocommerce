import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Muestra fotografía remota firmada (Supabase Storage) o miniatura local de ejemplo.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    required this.id,
    this.imageUrl,
    this.size = 56,
    this.available = true,
    super.key,
  });

  final String? id;
  final String? imageUrl;
  final double size;
  final bool available;

  static const _ids = {'prod-01', 'prod-02', 'prod-03', 'prod-04', 'prod-05'};
  static const int _decodeWidth = 320;

  /// Pre-decodifica en caché las miniaturas locales durante el arranque
  /// para evitar micro-tirones al mostrar Inicio, Pedidos o Catálogo.
  static void precacheAll(BuildContext context) {
    for (final id in _ids) {
      precacheImage(
        ResizeImage(AssetImage('assets/menu/$id.jpg'), width: _decodeWidth),
        context,
      ).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: Icon(
          LucideIcons.package,
          color: colors.primary,
          size: size * 0.42,
        ),
      ),
    );

    final hasRemoteUrl =
        imageUrl != null &&
        (imageUrl!.startsWith('https://') || imageUrl!.startsWith('http://'));

    Widget image;
    if (hasRemoteUrl) {
      image = Image.network(
        imageUrl!,
        cacheWidth: _decodeWidth,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (_ids.contains(id)) {
      image = Image.asset(
        'assets/menu/$id.jpg',
        cacheWidth: _decodeWidth,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: SizedBox.square(
        dimension: size,
        child: AnimatedOpacity(
          opacity: available ? 1 : 0.52,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          child: image,
        ),
      ),
    );
  }
}
