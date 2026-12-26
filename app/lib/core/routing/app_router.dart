import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/automation/presentation/automation_screen.dart';
import '../../features/billing/presentation/billing_screen.dart';
import '../../features/catalog/presentation/catalog_screen.dart';
import '../../features/conversations/presentation/conversation_detail_screen.dart';
import '../../features/conversations/presentation/conversations_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/integrations/presentation/integrations_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/orders/presentation/order_detail_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/settings/presentation/account_security_screen.dart';
import '../../features/settings/presentation/business_config_screen.dart';
import '../../features/settings/presentation/business_hub_screen.dart';
import '../../features/settings/presentation/help_screen.dart';
import '../../features/settings/presentation/reports_screen.dart';
import '../../shared/widgets/app_motion.dart';
import 'app_routes.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Página con transición interactiva de profundidad + gesto de arrastre desde
/// el borde izquierdo para volver (con parallax y compatibilidad total con Hero).
class _InteractiveDetailPage extends Page<void> {
  const _InteractiveDetailPage({required this.child, required super.key});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) {
    return _InteractiveDetailRoute(page: this);
  }
}

class _InteractiveDetailRoute extends PageRoute<void> {
  _InteractiveDetailRoute({required _InteractiveDetailPage page})
    : super(settings: page);

  _InteractiveDetailPage get _page => settings as _InteractiveDetailPage;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => MotionTokens.page;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _InteractiveBackGestureWrapper(route: this, child: _page.child);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    final primary = CurvedAnimation(
      parent: animation,
      curve: MotionTokens.emphasizedDecelerate,
      reverseCurve: Curves.easeInCubic,
    );
    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: MotionTokens.emphasizedDecelerate,
      reverseCurve: Curves.easeInCubic,
    );

    final slideIn = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(primary);
    final parallaxOut = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.18, 0.0),
    ).animate(secondary);
    final scaleOut = Tween<double>(begin: 1.0, end: 0.965).animate(secondary);

    return SlideTransition(
      position: parallaxOut,
      child: ScaleTransition(
        scale: scaleOut,
        child: SlideTransition(
          position: slideIn,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              // Zero-blur linear edge shadow for smooth GPU compositing.
              Positioned(
                left: -16,
                top: 0,
                bottom: 0,
                width: 16,
                child: IgnorePointer(
                  child: FadeTransition(
                    opacity: primary,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [Color(0x28000000), Color(0x00000000)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              RepaintBoundary(child: child),
            ],
          ),
        ),
      ),
    );
  }

  /// Permite que el gesto lateral controle la animación de retorno en vivo.
  void _handleDragStart() {
    navigator?.didStartUserGesture();
  }

  void _handleDragUpdate(double deltaFraction) {
    controller?.value = (controller!.value - deltaFraction).clamp(0.0, 1.0);
  }

  void _handleDragEnd(double velocityFraction) {
    final ctrl = controller;
    if (ctrl == null) {
      navigator?.didStopUserGesture();
      return;
    }

    final shouldPop = velocityFraction > 1.2 || ctrl.value < 0.62;
    if (shouldPop) {
      HapticFeedback.lightImpact();
      navigator?.pop();
      navigator?.didStopUserGesture();
    } else {
      ctrl
          .animateTo(
            1.0,
            duration: const Duration(milliseconds: 220),
            curve: MotionTokens.emphasizedDecelerate,
          )
          .whenComplete(() {
            if (isCurrent) {
              navigator?.didStopUserGesture();
            }
          });
    }
  }
}

class _InteractiveBackGestureWrapper extends StatefulWidget {
  const _InteractiveBackGestureWrapper({
    required this.route,
    required this.child,
  });

  final _InteractiveDetailRoute route;
  final Widget child;

  @override
  State<_InteractiveBackGestureWrapper> createState() =>
      _InteractiveBackGestureWrapperState();
}

class _InteractiveBackGestureWrapperState
    extends State<_InteractiveBackGestureWrapper> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final canPop = widget.route.canPop;
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!canPop || reduced) {
      return widget.child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 24,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) {
              if (!widget.route.canPop) return;
              _dragging = true;
              widget.route._handleDragStart();
            },
            onHorizontalDragUpdate: (details) {
              if (!_dragging) return;
              final width = MediaQuery.sizeOf(context).width;
              if (width > 0) {
                widget.route._handleDragUpdate(details.delta.dx / width);
              }
            },
            onHorizontalDragEnd: (details) {
              if (!_dragging) return;
              _dragging = false;
              final width = MediaQuery.sizeOf(context).width;
              final velocity =
                  (details.primaryVelocity ?? 0) / (width > 0 ? width : 360);
              widget.route._handleDragEnd(velocity);
            },
            onHorizontalDragCancel: () {
              if (!_dragging) return;
              _dragging = false;
              widget.route._handleDragEnd(-1.0);
            },
          ),
        ),
      ],
    );
  }
}

/// Transición Material Motion SharedAxis escalada para vistas contextuales y
/// flujos modales (Auth, Onboarding, Reportes, Planes, Ayuda).
CustomTransitionPage<void> _scaledAxisPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.scaled,
        child: child,
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen(authSessionProvider, (_, _) => refreshNotifier.notify());

  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(authSessionProvider);
      final isAuthRoute = state.matchedLocation == AppRoutes.auth;
      final isOnboardingRoute = state.matchedLocation == AppRoutes.onboarding;
      if (session == null && !isAuthRoute) {
        return AppRoutes.auth;
      }
      if (session != null &&
          !session.onboardingCompleted &&
          !isOnboardingRoute) {
        return AppRoutes.onboarding;
      }
      if (session != null && isAuthRoute) {
        return session.onboardingCompleted
            ? AppRoutes.dashboard
            : AppRoutes.onboarding;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) =>
            _scaledAxisPage(key: state.pageKey, child: const AuthScreen()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) => _scaledAxisPage(
          key: state.pageKey,
          child: const OnboardingScreen(),
        ),
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: (_, shell, branches) => BranchSwitcher(
          index: shell.currentIndex,
          branches: branches,
          onSelectBranch: (i) => shell.goBranch(i),
        ),
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.conversations,
                builder: (context, state) => const ConversationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.orders,
                builder: (context, state) => const OrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.catalog,
                builder: (context, state) => const CatalogScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.business,
                builder: (context, state) => const BusinessHubScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/conversaciones/:id',
        pageBuilder: (context, state) => _InteractiveDetailPage(
          key: state.pageKey,
          child: ConversationDetailScreen(
            threadId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/pedidos/:id',
        pageBuilder: (context, state) => _InteractiveDetailPage(
          key: state.pageKey,
          child: OrderDetailScreen(orderId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.businessConfig,
        pageBuilder: (context, state) => _InteractiveDetailPage(
          key: state.pageKey,
          child: const BusinessConfigScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.integrations,
        pageBuilder: (context, state) => _InteractiveDetailPage(
          key: state.pageKey,
          child: const IntegrationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.automation,
        pageBuilder: (context, state) => _InteractiveDetailPage(
          key: state.pageKey,
          child: const AutomationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.billing,
        pageBuilder: (context, state) =>
            _scaledAxisPage(key: state.pageKey, child: const BillingScreen()),
      ),
      GoRoute(
        path: AppRoutes.accountSecurity,
        pageBuilder: (context, state) => _InteractiveDetailPage(
          key: state.pageKey,
          child: const AccountSecurityScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.reports,
        pageBuilder: (context, state) =>
            _scaledAxisPage(key: state.pageKey, child: const ReportsScreen()),
      ),
      GoRoute(
        path: AppRoutes.help,
        pageBuilder: (context, state) =>
            _scaledAxisPage(key: state.pageKey, child: const HelpScreen()),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
