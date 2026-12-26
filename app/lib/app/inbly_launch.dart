import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme/app_theme.dart';
import '../shared/widgets/inbly_logo.dart';
import '../shared/widgets/product_photo.dart';

/// Full-bleed executive brand launch experience for Inbly.
///
/// Optimized for 60/120fps fluidity:
/// - Static gradient + batched dot matrix cached in its own RepaintBoundary.
/// - Dynamic aurora orbs & orbital rings painted with minimal draw calls.
/// - Zero full-screen Opacity/ShaderMask saveLayers during animation.
/// - Pre-decodes local menu thumbnails asynchronously while launching.
class InblyLaunch extends StatefulWidget {
  const InblyLaunch({required this.child, super.key});

  final Widget child;

  @override
  State<InblyLaunch> createState() => _InblyLaunchState();
}

class _InblyLaunchState extends State<InblyLaunch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );

  late final Animation<double> _exitCurve = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.80, 1.0, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _overlayOpacity = Tween<double>(
    begin: 1.0,
    end: 0.0,
  ).animate(_exitCurve);
  late final Animation<double> _overlayScale = Tween<double>(
    begin: 1.0,
    end: 1.04,
  ).animate(_exitCurve);
  late final Animation<double> _appScale = Tween<double>(
    begin: 0.972,
    end: 1.0,
  ).animate(_exitCurve);

  late final Animation<double> _badgeEnter = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.06, 0.36, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _logoEnter = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.08, 0.46, curve: Curves.easeOutBack),
  );
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.02, 0.32, curve: Curves.easeOut),
  );
  late final Animation<double> _subtitleEnter = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.22, 0.54, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _pillsEnter = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.32, 0.64, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _shimmerSweep = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.24, 0.70, curve: Curves.easeInOutSine),
  );
  late final Animation<double> _progressAnim = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.04, 0.82, curve: Curves.easeInOutCubic),
  );

  bool _visible = true;
  bool _precached = false;
  double? _tapTriggerProgress;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _visible) {
        setState(() => _visible = false);
      }
    });
    // Building the initial route can take longer than the animation on cold start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _visible && !_controller.isAnimating) {
        _controller.forward();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      ProductPhoto.precacheAll(context);
    }
    if (MediaQuery.disableAnimationsOf(context) && _visible) {
      _visible = false;
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleInteractiveTap() {
    if (!_visible || _controller.value >= 0.82) return;
    HapticFeedback.lightImpact();
    _tapTriggerProgress = _controller.value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    if (!_visible) {
      return widget.child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: true,
          child: IgnorePointer(
            ignoring: true,
            child: ScaleTransition(
              scale: _appScale,
              child: RepaintBoundary(child: widget.child),
            ),
          ),
        ),
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
          child: FadeTransition(
            opacity: _overlayOpacity,
            child: ScaleTransition(
              scale: _overlayScale,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleInteractiveTap,
                child: SizedBox.expand(
                  key: const ValueKey('inbly-launch'),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Layer 1: Static gradient + batched dot matrix (painted once!)
                      RepaintBoundary(
                        child: CustomPaint(
                          isComplex: true,
                          willChange: false,
                          painter: _StaticLaunchCanvasPainter(dark: dark),
                        ),
                      ),
                      // Layer 2: Lightweight dynamic aurora orbs & orbital rings
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (_, _) {
                            final t = _controller.value;
                            final tapPulse = _tapTriggerProgress == null
                                ? 0.0
                                : ((t - _tapTriggerProgress!) / 0.28).clamp(
                                    0.0,
                                    1.0,
                                  );
                            return CustomPaint(
                              willChange: true,
                              painter: _DynamicLaunchAuraPainter(
                                progress: t,
                                dark: dark,
                                tapPulse: tapPulse,
                              ),
                            );
                          },
                        ),
                      ),
                      // Layer 3: Choreographed foreground hero (zero full-tree rebuilds)
                      SafeArea(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final compact =
                                constraints.maxHeight < 620 ||
                                constraints.maxWidth < 360;
                            return Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 440,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 22 : 32,
                                    vertical: compact ? 18 : 28,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: SizedBox(
                                      width: math.min(
                                        constraints.maxWidth -
                                            (compact ? 44 : 64),
                                        376,
                                      ),
                                      height: math.max(
                                        constraints.maxHeight -
                                            (compact ? 36 : 56),
                                        420,
                                      ),
                                      child: Column(
                                        children: [
                                          const Spacer(flex: 3),
                                          FadeTransition(
                                            opacity: _badgeEnter,
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: const Offset(0, 0.35),
                                                end: Offset.zero,
                                              ).animate(_badgeEnter),
                                              child: const _EyebrowBadge(),
                                            ),
                                          ),
                                          SizedBox(height: compact ? 20 : 26),
                                          FadeTransition(
                                            opacity: Tween<double>(
                                              begin: 0.65,
                                              end: 1.0,
                                            ).animate(_logoFade),
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: const Offset(0, 0.14),
                                                end: Offset.zero,
                                              ).animate(_logoFade),
                                              child: ScaleTransition(
                                                scale: Tween<double>(
                                                  begin: 0.89,
                                                  end: 1.0,
                                                ).animate(_logoEnter),
                                                child: _ShimmerLogoFrame(
                                                  sweep: _shimmerSweep,
                                                  child: const InblyLogo(
                                                    width: 226,
                                                    reversed: true,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: compact ? 16 : 20),
                                          FadeTransition(
                                            opacity: _subtitleEnter,
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: const Offset(0, 0.35),
                                                end: Offset.zero,
                                              ).animate(_subtitleEnter),
                                              child: Text(
                                                'Automatiza tus ventas, pedidos y cobros',
                                                textAlign: TextAlign.center,
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      color: const Color(
                                                        0xFFD8F3EA,
                                                      ),
                                                      fontSize: compact
                                                          ? 13.5
                                                          : 15,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      letterSpacing: -0.1,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: compact ? 18 : 24),
                                          FadeTransition(
                                            opacity: _pillsEnter,
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: const Offset(0, 0.35),
                                                end: Offset.zero,
                                              ).animate(_pillsEnter),
                                              child: const Wrap(
                                                alignment: WrapAlignment.center,
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: [
                                                  _CapabilityChip(
                                                    icon: LucideIcons
                                                        .messageCircle,
                                                    label: 'WhatsApp',
                                                  ),
                                                  _CapabilityChip(
                                                    icon: LucideIcons.package,
                                                    label: 'Catálogo',
                                                  ),
                                                  _CapabilityChip(
                                                    icon:
                                                        LucideIcons.shieldCheck,
                                                    label: 'Cobros',
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const Spacer(flex: 4),
                                          AnimatedBuilder(
                                            animation: _progressAnim,
                                            builder: (_, _) => _LaunchProgressCapsule(
                                              value: _progressAnim.value,
                                              statusText:
                                                  _controller.value >= 0.48
                                                  ? 'Listo para atender tu negocio'
                                                  : 'Preparando tu espacio comercial...',
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EyebrowBadge extends StatelessWidget {
  const _EyebrowBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.mint.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.mint.withValues(alpha: 0.60),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'ASISTENTE COMERCIAL',
            style: TextStyle(
              color: Color(0xFFD5F4EA),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Framed brand signature with a zero-saveLayer clipped specular light sweep.
class _ShimmerLogoFrame extends StatelessWidget {
  const _ShimmerLogoFrame({required this.sweep, required this.child});

  final Animation<double> sweep;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.11),
              Colors.white.withValues(alpha: 0.04),
            ],
          ),
          border: Border.all(
            color: AppColors.mint.withValues(alpha: 0.24),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF021415).withValues(alpha: 0.36),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 20,
                ),
                child: child,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: sweep,
                    builder: (_, _) {
                      final s = sweep.value;
                      if (s <= 0.01 || s >= 0.99) {
                        return const SizedBox.shrink();
                      }
                      final dx = -0.8 + (2.6 * s);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(dx - 0.55, -0.9),
                            end: Alignment(dx + 0.55, 0.9),
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: 0.18),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapabilityChip extends StatelessWidget {
  const _CapabilityChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppColors.mint),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFE4F9F2),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _LaunchProgressCapsule extends StatelessWidget {
  const _LaunchProgressCapsule({required this.value, required this.statusText});

  final double value;
  final String statusText;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Abriendo Inbly',
          value: '${(clamped * 100).round()}%',
          child: SizedBox(
            width: 172,
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: math.max(0.08, clamped),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF1DAE9D),
                          AppColors.mint,
                          Color(0xFFF4FFFA),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.mint.withValues(alpha: 0.55),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Text(
            statusText,
            key: ValueKey(statusText),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF9AC8BC),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );
  }
}

/// Static background layer painted once and cached by its RepaintBoundary.
class _StaticLaunchCanvasPainter extends CustomPainter {
  const _StaticLaunchCanvasPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = Offset(size.width * 0.5, size.height * 0.44);

    // 1. Deep multi-stop executive petrol-emerald gradient base.
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [
                Color(0xFF021214),
                Color(0xFF052325),
                Color(0xFF083935),
                Color(0xFF052424),
              ]
            : const [
                Color(0xFF031B1D),
                Color(0xFF063432),
                Color(0xFF0A5448),
                Color(0xFF052E2C),
              ],
        stops: const [0.0, 0.36, 0.74, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // 2. Architectural dot matrix batched into a SINGLE drawRawPoints call
    // with radial gradient shader (instead of 500+ individual drawCircle calls).
    const spacing = 28.0;
    final maxDist = math.max(size.width, size.height) * 0.54;
    final coords = <double>[];
    for (double y = spacing * 0.5; y < size.height; y += spacing) {
      for (double x = spacing * 0.5; x < size.width; x += spacing) {
        final dx = x - center.dx;
        final dy = y - center.dy;
        if ((dx * dx) + (dy * dy) <= maxDist * maxDist) {
          coords
            ..add(x)
            ..add(y);
        }
      }
    }
    if (coords.isNotEmpty) {
      final dotPaint = Paint()
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..shader = RadialGradient(
          colors: [
            AppColors.mint.withValues(alpha: 0.11),
            AppColors.mint.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxDist));
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.fromList(coords),
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_StaticLaunchCanvasPainter old) => old.dark != dark;
}

/// Lightweight animated layer (~10 draw calls/frame) for aurora orbs and rings.
class _DynamicLaunchAuraPainter extends CustomPainter {
  const _DynamicLaunchAuraPainter({
    required this.progress,
    required this.dark,
    required this.tapPulse,
  });

  final double progress;
  final bool dark;
  final double tapPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.44);
    final shortest = math.min(size.width, size.height);

    // 1. Soft drifting aurora light orbs in Inbly brand tones.
    final drift = math.sin(progress * math.pi);
    _drawAuroraOrb(
      canvas,
      center: Offset(
        size.width * (0.16 + 0.08 * progress),
        size.height * (0.16 + 0.04 * drift),
      ),
      radius: shortest * 0.66,
      color: AppColors.mint.withValues(alpha: dark ? 0.15 : 0.20),
    );
    _drawAuroraOrb(
      canvas,
      center: Offset(
        size.width * (0.86 - 0.08 * progress),
        size.height * (0.80 - 0.05 * drift),
      ),
      radius: shortest * 0.74,
      color: const Color(0xFF1DAE9D).withValues(alpha: dark ? 0.16 : 0.22),
    );
    _drawAuroraOrb(
      canvas,
      center: center,
      radius: shortest * (0.44 + 0.07 * progress),
      color: AppColors.mint.withValues(alpha: dark ? 0.10 : 0.14),
    );

    // 2. Concentric orbital rings & luminous rotating arcs.
    final ringScale = 0.86 + 0.16 * Curves.easeOutCubic.transform(progress);
    final radii = [shortest * 0.28, shortest * 0.42, shortest * 0.58];
    for (var i = 0; i < radii.length; i++) {
      final r = radii[i] * ringScale;
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == 0 ? 1.15 : 0.85
        ..color = AppColors.mint.withValues(alpha: 0.14 - (i * 0.035));
      canvas.drawCircle(center, r, ringPaint);

      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = AppColors.mint.withValues(alpha: 0.34 - (i * 0.08));
      final startAngle =
          (-math.pi * 0.65) +
          (progress * 0.85 * (i.isEven ? 1 : -1)) +
          (i * 1.4);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        startAngle,
        0.55 - (i * 0.1),
        false,
        arcPaint,
      );
    }

    // 3. Interactive tap ripple ring.
    if (tapPulse > 0.0 && tapPulse < 1.0) {
      final rippleRadius =
          shortest * (0.14 + 0.52 * Curves.easeOut.transform(tapPulse));
      final ripplePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1 - tapPulse)
        ..color = AppColors.mint.withValues(alpha: 0.42 * (1 - tapPulse));
      canvas.drawCircle(center, rippleRadius, ripplePaint);
    }

    // 4. Diagonal soft specular glass beam sweeping across the canvas.
    final beamT = const Interval(
      0.12,
      0.78,
      curve: Curves.easeInOut,
    ).transform(progress);
    if (beamT > 0 && beamT < 1) {
      final beamX = -size.width * 0.4 + (size.width * 1.8 * beamT);
      final beamRect = Rect.fromLTWH(
        beamX - size.width * 0.25,
        -size.height * 0.3,
        size.width * 0.5,
        size.height * 1.6,
      );
      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.transparent,
            AppColors.mint.withValues(alpha: 0.06),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(beamRect);
      canvas.save();
      canvas.translate(size.width * 0.5, size.height * 0.5);
      canvas.rotate(-0.32);
      canvas.translate(-size.width * 0.5, -size.height * 0.5);
      canvas.drawRect(beamRect, beamPaint);
      canvas.restore();
    }
  }

  void _drawAuroraOrb(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_DynamicLaunchAuraPainter old) =>
      old.progress != progress || old.dark != dark || old.tapPulse != tapPulse;
}
