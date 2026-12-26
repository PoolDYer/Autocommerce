import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Tokens de movimiento de Inbly (curvas Material 3 + duraciones calibradas,
/// respetando siempre el ajuste del sistema reduced-motion).
abstract final class MotionTokens {
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration page = Duration(milliseconds: 340);
  static const Duration slow = Duration(milliseconds: 460);
  static const Duration staggerStep = Duration(milliseconds: 36);

  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve spring = Curves.easeOutBack;
  static const Curve smooth = Curves.easeInOutCubic;
}

/// Entrada animada reutilizable con stagger expresivo (fade + slide + escala sutil).
///
/// Omite animaciones cuando `reduced-motion` está activo o en ítems fuera del
/// primer pliegue (`index >= 6`) para mantener scroll fluido a 60/120fps.
class MotionEntrance extends StatelessWidget {
  const MotionEntrance({
    required this.child,
    this.index = 0,
    this.slideY = 0.04,
    this.slideX = 0.0,
    super.key,
  });

  final Widget child;
  final int index;
  final double slideY;
  final double slideX;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || index >= 6) {
      return child;
    }

    final delay = Duration(
      milliseconds: MotionTokens.staggerStep.inMilliseconds * index,
    );

    // Keep the card's paint separate from the moving entrance transforms.
    final content = child is RepaintBoundary
        ? child
        : RepaintBoundary(child: child);
    var effect = content
        .animate(delay: delay)
        .fadeIn(
          duration: MotionTokens.medium,
          curve: MotionTokens.emphasizedDecelerate,
        )
        .scale(
          begin: const Offset(0.975, 0.975),
          end: const Offset(1, 1),
          duration: MotionTokens.medium,
          curve: MotionTokens.emphasizedDecelerate,
        );

    if (slideY != 0) {
      effect = effect.slideY(
        begin: slideY,
        end: 0,
        duration: MotionTokens.medium,
        curve: MotionTokens.emphasizedDecelerate,
      );
    }

    if (slideX != 0) {
      effect = effect.slideX(
        begin: slideX,
        end: 0,
        duration: MotionTokens.medium,
        curve: MotionTokens.emphasizedDecelerate,
      );
    }

    return effect;
  }
}

/// Intercambia íconos, insignias o estados con un pop elástico suave.
class MotionSwap extends StatelessWidget {
  const MotionSwap({
    required this.value,
    required this.child,
    this.duration = MotionTokens.fast,
    super.key,
  });

  final Object? value;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final keyed = KeyedSubtree(key: ValueKey(value), child: child);
    if (MediaQuery.disableAnimationsOf(context)) {
      return keyed;
    }
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: MotionTokens.spring,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.84, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: keyed,
    );
  }
}

/// Transición direccional suave al cambiar filtros o vistas de contenido.
class MotionContentSwitch extends StatelessWidget {
  const MotionContentSwitch({
    required this.switchKey,
    required this.child,
    this.direction = 1,
    super.key,
  });

  final Object? switchKey;
  final Widget child;
  final double direction;

  @override
  Widget build(BuildContext context) {
    final keyed = KeyedSubtree(key: ValueKey(switchKey), child: child);
    if (MediaQuery.disableAnimationsOf(context)) {
      return keyed;
    }
    return AnimatedSwitcher(
      duration: MotionTokens.medium,
      switchInCurve: MotionTokens.emphasizedDecelerate,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (child, animation) {
        final isIncoming = child.key == ValueKey(switchKey);
        final beginOffset = isIncoming
            ? Offset(0.045 * direction, 0.015)
            : Offset(-0.03 * direction, 0);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(animation),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.986, end: 1.0).animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: keyed,
    );
  }
}

/// Micro-interacción táctil con escala suave para botones, avatares y marca.
class InteractiveScaleTap extends StatefulWidget {
  const InteractiveScaleTap({
    required this.child,
    this.onTap,
    this.pressedScale = 0.95,
    this.borderRadius = 16,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final double borderRadius;

  @override
  State<InteractiveScaleTap> createState() => _InteractiveScaleTapState();
}

class _InteractiveScaleTapState extends State<InteractiveScaleTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: (!reduced && _pressed) ? widget.pressedScale : 1.0,
      duration: reduced ? Duration.zero : MotionTokens.micro,
      curve: MotionTokens.emphasized,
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
          onHighlightChanged: (v) {
            if (_pressed != v) setState(() => _pressed = v);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Tarjeta táctil interactiva con respuesta física de presión, brillo especular
/// en el punto de contacto y feedback háptico.
///
/// Optimizada para scroll fluido:
/// - Las tarjetas sin `onTap` omiten `InkWell`, `AnimatedScale` y `Stack`.
/// - El estado presionado solo se activa vía `onHighlightChanged` para no
///   disparar animaciones falsas al iniciar gestos de scroll.
class TactileCard extends StatefulWidget {
  const TactileCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.color,
    this.gradient,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;

  @override
  State<TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<TactileCard> {
  bool _pressed = false;
  Offset? _pressOrigin;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) {
      return;
    }
    setState(() {
      _pressed = value;
      if (!value) _pressOrigin = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final bg =
        widget.color ?? theme.cardTheme.color ?? theme.colorScheme.surface;
    final border = widget.borderColor ?? Colors.transparent;
    final radius = BorderRadius.circular(widget.borderRadius);

    // Fast path for non-interactive cards: zero gesture/animation overhead.
    if (widget.onTap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          gradient: widget.gradient,
          borderRadius: radius,
          border: border == Colors.transparent
              ? null
              : Border.all(color: border),
          boxShadow: isDark
              ? const []
              : const [
                  BoxShadow(
                    color: Color(0x0B043C34),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: Padding(padding: widget.padding, child: widget.child),
      );
    }

    final cardContent = AnimatedContainer(
      duration: reduced ? Duration.zero : MotionTokens.fast,
      curve: MotionTokens.emphasized,
      decoration: BoxDecoration(
        color: bg,
        gradient: widget.gradient,
        borderRadius: radius,
        border: Border.all(
          color: _pressed
              ? theme.colorScheme.primary.withValues(alpha: 0.48)
              : border,
          width: _pressed ? 1.2 : 1.0,
        ),
        boxShadow: isDark
            ? [
                if (_pressed)
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                    blurRadius: 10,
                    spreadRadius: -2,
                  ),
              ]
            : [
                BoxShadow(
                  color: _pressed
                      ? theme.colorScheme.primary.withValues(alpha: 0.12)
                      : const Color(0x0B043C34),
                  blurRadius: _pressed ? 6 : 14,
                  offset: Offset(0, _pressed ? 2 : 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            if (!reduced && _pressed && _pressOrigin != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _TouchSheenPainter(
                      origin: _pressOrigin!,
                      color: theme.colorScheme.primary.withValues(
                        alpha: isDark ? 0.14 : 0.08,
                      ),
                    ),
                  ),
                ),
              ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: radius,
                splashColor: theme.colorScheme.primary.withValues(alpha: 0.10),
                highlightColor: theme.colorScheme.primary.withValues(
                  alpha: 0.04,
                ),
                onTapDown: (details) {
                  // Record pointer location without setState so scroll gestures
                  // never trigger accidental press animations.
                  _pressOrigin = details.localPosition;
                },
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onTap!();
                },
                onHighlightChanged: _setPressed,
                child: Padding(padding: widget.padding, child: widget.child),
              ),
            ),
          ],
        ),
      ),
    );

    if (reduced) {
      return cardContent;
    }

    return AnimatedScale(
      scale: _pressed ? 0.978 : 1.0,
      duration: MotionTokens.fast,
      curve: MotionTokens.emphasized,
      child: cardContent,
    );
  }
}

class _TouchSheenPainter extends CustomPainter {
  const _TouchSheenPainter({required this.origin, required this.color});

  final Offset origin;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.longestSide * 0.65).clamp(80.0, 260.0);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: origin, radius: radius));
    canvas.drawCircle(origin, radius, paint);
  }

  @override
  bool shouldRepaint(_TouchSheenPainter old) =>
      old.origin != origin || old.color != color;
}

class MotionValue extends StatelessWidget {
  const MotionValue(this.value, {this.style, super.key});

  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = Text(value, key: ValueKey(value), style: style);
    if (MediaQuery.disableAnimationsOf(context)) return text;
    return AnimatedSwitcher(
      duration: MotionTokens.medium,
      switchInCurve: MotionTokens.emphasizedDecelerate,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.22),
            end: Offset.zero,
          ).animate(animation),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(animation),
            child: child,
          ),
        ),
      ),
      child: text,
    );
  }
}

/// Staggers the short, fixed sections of a settings page on first appearance.
class MotionList extends StatelessWidget {
  const MotionList({required this.padding, required this.children, super.key});

  final EdgeInsetsGeometry padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    var index = 0;
    return ListView(
      padding: padding,
      cacheExtent: 420,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        for (final child in children)
          if (child is SizedBox)
            child
          else
            MotionEntrance(index: index++, child: child),
      ],
    );
  }
}
