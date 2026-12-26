import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/config/app_config.dart';
import '../core/routing/app_routes.dart';
import '../core/theme/appearance.dart';
import '../features/conversations/application/conversations_controller.dart';
import '../features/conversations/domain/conversation_models.dart';
import '../shared/widgets/app_motion.dart';
import '../shared/widgets/inbly_logo.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _selectBranch(int index) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final environmentLabel = ref.watch(
      appConfigProvider.select(
        (c) => c.isDemoMode ? c.environment.displayLabel : null,
      ),
    );
    final pendingHandoffs = ref.watch(
      conversationsProvider.select(
        (threads) => threads
            .where((t) => t.state == ConversationState.humanHandoff)
            .length,
      ),
    );

    return Scaffold(
      body: Column(
        children: [
          _BrandBar(
            environment: environmentLabel,
            onBrandTap: () {
              if (navigationShell.currentIndex != 0) {
                _selectBranch(0);
              }
            },
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: navigationShell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: RepaintBoundary(
        child: _Destinations(
          index: navigationShell.currentIndex,
          pending: pendingHandoffs,
          onSelect: _selectBranch,
        ),
      ),
    );
  }
}

class _Destinations extends StatelessWidget {
  const _Destinations({
    required this.index,
    required this.pending,
    required this.onSelect,
  });

  final int index;
  final int pending;
  final ValueChanged<int> onSelect;

  static const _icons = [
    LucideIcons.house,
    LucideIcons.messagesSquare,
    LucideIcons.shoppingBag,
    LucideIcons.package,
    LucideIcons.store,
  ];

  void _scrubToPosition(double localX, double width) {
    if (width <= 0) return;
    final target = ((localX / width) * _icons.length).floor().clamp(
      0,
      _icons.length - 1,
    );
    if (target != index) {
      onSelect(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final compact = MediaQuery.sizeOf(context).width < 600;
    final labels = [
      'Inicio',
      compact ? 'Chats' : 'Conversaciones',
      'Pedidos',
      'Catálogo',
      'Negocio',
    ];
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced ? Duration.zero : MotionTokens.medium;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: dark
                ? colors.outlineVariant.withValues(alpha: 0.7)
                : colors.outlineVariant.withValues(alpha: 0.65),
          ),
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x36000000) : const Color(0x1603312A),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final alignX = -1 + 2 * index / (labels.length - 1);
              return GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragUpdate: reduced
                    ? null
                    : (details) => _scrubToPosition(
                        details.localPosition.dx,
                        constraints.maxWidth,
                      ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Sliding luminous active capsule
                    Positioned.fill(
                      child: AnimatedAlign(
                        duration: duration,
                        curve: MotionTokens.emphasizedDecelerate,
                        alignment: Alignment(alignX, 0),
                        child: FractionallySizedBox(
                          widthFactor: 1 / labels.length,
                          heightFactor: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 2,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.primaryContainer.withValues(
                                  alpha: dark ? 0.78 : 0.72,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: colors.primary.withValues(
                                    alpha: dark ? 0.24 : 0.14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Top glowing indicator bar
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: AnimatedAlign(
                        duration: duration,
                        curve: MotionTokens.emphasizedDecelerate,
                        alignment: Alignment(alignX, 0),
                        child: FractionallySizedBox(
                          widthFactor: 1 / labels.length,
                          child: Center(
                            child: Container(
                              height: 3,
                              width: 24,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(99),
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.primary.withValues(
                                      alpha: 0.40,
                                    ),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < labels.length; i++)
                          Expanded(
                            child: Semantics(
                              selected: index == i,
                              button: true,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => onSelect(i),
                                  borderRadius: BorderRadius.circular(24),
                                  splashColor: colors.primary.withValues(
                                    alpha: 0.10,
                                  ),
                                  highlightColor: Colors.transparent,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 2,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedSlide(
                                          duration: duration,
                                          curve: MotionTokens.spring,
                                          offset: Offset(
                                            0,
                                            index == i ? -0.06 : 0,
                                          ),
                                          child: AnimatedScale(
                                            duration: duration,
                                            curve: MotionTokens.spring,
                                            scale: index == i ? 1.12 : 1.0,
                                            child: MotionSwap(
                                              value: (
                                                i == index,
                                                i == 1 ? pending : 0,
                                              ),
                                              child: Badge(
                                                isLabelVisible:
                                                    i == 1 && pending > 0,
                                                label: Text('$pending'),
                                                backgroundColor: colors.primary,
                                                textColor: colors.onPrimary,
                                                child: Icon(
                                                  _icons[i],
                                                  size: 21,
                                                  color: index == i
                                                      ? colors.primary
                                                      : colors.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: AnimatedDefaultTextStyle(
                                            duration: duration,
                                            curve: MotionTokens.emphasized,
                                            style: theme.textTheme.labelSmall!
                                                .copyWith(
                                                  fontSize: 11,
                                                  letterSpacing: -0.15,
                                                  fontWeight: index == i
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                  color: index == i
                                                      ? colors.primary
                                                      : colors.onSurfaceVariant,
                                                ),
                                            child: Text(labels[i]),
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
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Interactive horizontal-swipe and tap-animated branch container.
///
/// Optimized for 120fps fluidity:
/// - Each branch is isolated in a RepaintBoundary for GPU-composited slides.
/// - Interactive drag updates a ValueNotifier with zero widget setState calls.
/// - Cancelled drags glide smoothly back to rest via a dedicated snap-back curve.
class BranchSwitcher extends StatefulWidget {
  const BranchSwitcher({
    required this.index,
    required this.branches,
    this.onSelectBranch,
    super.key,
  });

  final int index;
  final List<Widget> branches;
  final ValueChanged<int>? onSelectBranch;

  @override
  State<BranchSwitcher> createState() => _BranchSwitcherState();
}

class _BranchSwitcherState extends State<BranchSwitcher>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MotionTokens.page,
    value: 1,
  );
  late final AnimationController _snapBackController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  final ValueNotifier<double> _dragDeltaPx = ValueNotifier<double>(0);
  late final Listenable _motionListenable = Listenable.merge([
    _controller,
    _dragDeltaPx,
  ]);

  int? _leaving;
  double _direction = 1;
  bool _reduced = false;
  bool _isDragging = false;
  double _snapStartDelta = 0;
  double _pendingStartProgress = 0;
  double _viewportWidth = 360;

  @override
  void initState() {
    super.initState();
    _snapBackController.addListener(_tickSnapBack);
    _snapBackController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _isDragging = false;
        _dragDeltaPx.value = 0;
      }
    });
  }

  void _tickSnapBack() {
    final t = Curves.easeOutCubic.transform(_snapBackController.value);
    _dragDeltaPx.value = _snapStartDelta * (1.0 - t);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _leaving = null;
      _isDragging = false;
      _snapBackController.stop();
      _dragDeltaPx.value = 0;
      _pendingStartProgress = 0;
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(BranchSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index || _reduced) return;

    final startProgress = _pendingStartProgress;
    _pendingStartProgress = 0;
    _snapBackController.stop();
    _isDragging = false;
    _dragDeltaPx.value = 0;
    _direction = widget.index > oldWidget.index ? 1 : -1;
    _leaving = oldWidget.index;
    _controller.forward(from: startProgress);
  }

  @override
  void dispose() {
    _snapBackController
      ..removeListener(_tickSnapBack)
      ..dispose();
    _controller.dispose();
    _dragDeltaPx.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    if (_reduced || widget.onSelectBranch == null) return;
    _snapBackController.stop();
    _isDragging = true;
    _leaving = null;
    _pendingStartProgress = 0;
    _dragDeltaPx.value = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_isDragging || _reduced) return;
    final width = math.max(1.0, _viewportWidth);
    final current = _dragDeltaPx.value;
    var nextDelta = current + details.delta.dx;
    final atFirst = widget.index == 0 && nextDelta > 0;
    final atLast = widget.index == widget.branches.length - 1 && nextDelta < 0;
    if (atFirst || atLast) {
      // Gentle rubber-band resistance at the ends.
      nextDelta = current + (details.delta.dx * 0.22);
    }
    _dragDeltaPx.value = nextDelta.clamp(-width, width);
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_isDragging || _reduced) return;
    final width = math.max(1.0, _viewportWidth);
    final velocity = details.primaryVelocity ?? 0;
    final current = _dragDeltaPx.value;
    final fraction = current / width;

    int? target;
    if ((fraction < -0.24 || velocity < -380) &&
        widget.index < widget.branches.length - 1) {
      target = widget.index + 1;
    } else if ((fraction > 0.24 || velocity > 380) && widget.index > 0) {
      target = widget.index - 1;
    }

    if (target != null && widget.onSelectBranch != null) {
      _pendingStartProgress = fraction.abs().clamp(0.0, 0.92);
      HapticFeedback.selectionClick();
      widget.onSelectBranch!(target);
      return;
    }

    _animateSnapBack(current);
  }

  void _onDragCancel() {
    if (!_isDragging) return;
    _animateSnapBack(_dragDeltaPx.value);
  }

  void _animateSnapBack(double fromDelta) {
    if (fromDelta.abs() < 0.5) {
      _isDragging = false;
      _dragDeltaPx.value = 0;
      return;
    }
    _snapStartDelta = fromDelta;
    _snapBackController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _onDragCancel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.max(1.0, constraints.maxWidth);
          _viewportWidth = width;

          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (var i = 0; i < widget.branches.length; i++)
                  _buildBranch(i, width),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBranch(int i, double width) {
    final active = i == widget.index;
    final branch = TickerMode(
      enabled: active,
      child: ExcludeFocus(
        excluding: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: IgnorePointer(
            ignoring: !active,
            child: RepaintBoundary(
              child: HeroMode(enabled: active, child: widget.branches[i]),
            ),
          ),
        ),
      ),
    );

    // Keep the same ancestors at rest and in motion so a navigator never
    // needs to move its subtree when a transform becomes the identity.
    Widget frame(double dx, double scale, double scrimAlpha) {
      return FractionalTranslation(
        translation: Offset(dx, 0),
        child: Transform.scale(
          scale: scale,
          child: Stack(
            fit: StackFit.expand,
            children: [
              branch,
              if (scrimAlpha > 0.005)
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: scrimAlpha),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // Reuse the resting frame for tabs outside the gesture.
    final resting = Offstage(offstage: !active, child: frame(0, 1, 0));
    return AnimatedBuilder(
      animation: _motionListenable,
      builder: (context, _) {
        final draggingNow = _isDragging || _snapBackController.isAnimating;
        final dragFraction = draggingNow
            ? (_dragDeltaPx.value / width).clamp(-1.0, 1.0)
            : 0.0;
        final neighbor = widget.index - dragFraction.sign.toInt();
        final hasNeighbor =
            dragFraction != 0 &&
            neighbor >= 0 &&
            neighbor < widget.branches.length;
        final isDragPreview = hasNeighbor && i == neighbor;
        final isLeaving =
            !draggingNow && i == _leaving && !_controller.isCompleted;
        if (!active && !isDragPreview && !isLeaving) return resting;
        if (!draggingNow && _controller.isCompleted) return resting;

        // Pure GPU-composited opaque slide + subtle parallax +
        // lightweight scrim (ZERO full-screen Opacity saveLayers!).
        double dx = 0.0;
        double scale = 1.0;
        double scrimAlpha = 0.0;

        if (draggingNow) {
          final absF = dragFraction.abs();
          if (active) {
            dx = !hasNeighbor ? dragFraction * 0.25 : dragFraction;
            scale = 1.0 - (0.025 * absF);
            scrimAlpha = !hasNeighbor ? 0.0 : 0.14 * absF;
          } else if (isDragPreview) {
            final incomingDir = dragFraction < 0 ? 1.0 : -1.0;
            dx = incomingDir + dragFraction;
            scale = 0.975 + (0.025 * absF);
          }
        } else if (!_reduced && !_controller.isCompleted) {
          final t = MotionTokens.emphasizedDecelerate.transform(
            _controller.value,
          );
          if (active) {
            dx = (1 - t) * _direction;
            scale = 0.98 + (0.02 * t);
          } else if (isLeaving) {
            dx = -t * _direction;
            scale = 1.0 - (0.025 * t);
            scrimAlpha = 0.12 * t;
          }
        }

        return Offstage(offstage: false, child: frame(dx, scale, scrimAlpha));
      },
    );
  }
}

class _BrandBar extends ConsumerWidget {
  const _BrandBar({this.environment, this.onBrandTap});

  final String? environment;
  final VoidCallback? onBrandTap;

  static const _modes = {
    ThemeMode.system: ('Sistema', Icons.brightness_auto_outlined),
    ThemeMode.light: ('Claro', Icons.light_mode_outlined),
    ThemeMode.dark: ('Oscuro', Icons.dark_mode_outlined),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appearanceProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
          child: Row(
            children: [
              InteractiveScaleTap(
                onTap: onBrandTap,
                borderRadius: 12,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: InblyLogo(width: 86),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: environment == null
                      ? const SizedBox.shrink()
                      : Tooltip(
                          message: 'Ver la ayuda de la demo',
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              context.push(AppRoutes.help);
                            },
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'MODO ${environment!.toUpperCase()}',
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: colors.primary,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                Text(
                                  'Sin envíos ni cobros reales',
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
              PopupMenuButton<ThemeMode>(
                tooltip: 'Apariencia',
                initialValue: mode,
                position: PopupMenuPosition.under,
                icon: MotionSwap(
                  value: mode,
                  child: Icon(_modes[mode]!.$2, size: 22),
                ),
                onSelected: (value) async {
                  HapticFeedback.selectionClick();
                  final saved = await ref
                      .read(appearanceProvider.notifier)
                      .select(value);
                  if (!saved && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Este cambio de tema solo se aplicará durante la sesión actual.',
                        ),
                      ),
                    );
                  }
                },
                itemBuilder: (context) => [
                  for (final entry in _modes.entries)
                    PopupMenuItem(
                      value: entry.key,
                      child: Row(
                        children: [
                          Icon(entry.value.$2, size: 20),
                          const SizedBox(width: 12),
                          Expanded(child: Text(entry.value.$1)),
                          if (mode == entry.key)
                            Icon(
                              Icons.check_rounded,
                              color: colors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
