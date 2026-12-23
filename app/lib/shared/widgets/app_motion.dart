import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Tokens de movimiento (duraciones 160–320ms, respetando reduced-motion).
abstract final class MotionTokens {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration staggerStep = Duration(milliseconds: 45);
  static const Curve emphasized = Curves.easeOutCubic;
}

/// Entrada animada reutilizable con stagger sutil (fade + slide vertical).
///
/// Respeta automáticamente `MediaQuery.disableAnimationsOf(context)` para
/// accesibilidad (reduced motion).
class MotionEntrance extends StatelessWidget {
  const MotionEntrance({
    required this.child,
    this.index = 0,
    this.slideY = 0.06,
    super.key,
  });

  final Widget child;
  final int index;
  final double slideY;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    final clampedIndex = index.clamp(0, 8);
    final delay = Duration(
      milliseconds: MotionTokens.staggerStep.inMilliseconds * clampedIndex,
    );

    return child
        .animate(delay: delay)
        .fadeIn(duration: MotionTokens.medium, curve: MotionTokens.emphasized)
        .slideY(
          begin: slideY,
          end: 0,
          duration: MotionTokens.medium,
          curve: MotionTokens.emphasized,
        );
  }
}

/// Tarjeta táctil empresarial con respuesta de escala suave y feedback háptico.
class TactileCard extends StatefulWidget {
  const TactileCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.color,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;

  @override
  State<TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<TactileCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg =
        widget.color ?? theme.cardTheme.color ?? theme.colorScheme.surface;
    final border = widget.borderColor ?? theme.colorScheme.outlineVariant;

    final cardContent = AnimatedContainer(
      duration: MotionTokens.fast,
      curve: MotionTokens.emphasized,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: _pressed
              ? theme.colorScheme.primary.withValues(alpha: 0.45)
              : border,
        ),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: const Color(0x0B0F172A),
                  blurRadius: _pressed ? 6 : 16,
                  offset: Offset(0, _pressed ? 2 : 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          onTap: widget.onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  widget.onTap!();
                },
          onHighlightChanged: _setPressed,
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );

    if (MediaQuery.disableAnimationsOf(context) || widget.onTap == null) {
      return cardContent;
    }

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: MotionTokens.fast,
      curve: MotionTokens.emphasized,
      child: cardContent,
    );
  }
}
