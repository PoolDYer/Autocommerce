import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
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
import 'app_routes.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Transición Material Motion SharedAxis horizontal para pantallas de detalle.
CustomTransitionPage<void> _sharedAxisPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.horizontal,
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
      if (session == null && !isAuthRoute) {
        return AppRoutes.auth;
      }
      if (session != null && isAuthRoute) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) =>
            _sharedAxisPage(key: state.pageKey, child: const AuthScreen()),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: const OnboardingScreen(),
        ),
      ),
      StatefulShellRoute.indexedStack(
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
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: ConversationDetailScreen(
            threadId: state.pathParameters['id']!,
          ),
        ),
      ),
      GoRoute(
        path: '/pedidos/:id',
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: OrderDetailScreen(orderId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.businessConfig,
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: const BusinessConfigScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.integrations,
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: const IntegrationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.automation,
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: const AutomationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.billing,
        pageBuilder: (context, state) =>
            _sharedAxisPage(key: state.pageKey, child: const BillingScreen()),
      ),
      GoRoute(
        path: AppRoutes.accountSecurity,
        pageBuilder: (context, state) => _sharedAxisPage(
          key: state.pageKey,
          child: const AccountSecurityScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.reports,
        pageBuilder: (context, state) =>
            _sharedAxisPage(key: state.pageKey, child: const ReportsScreen()),
      ),
      GoRoute(
        path: AppRoutes.help,
        pageBuilder: (context, state) =>
            _sharedAxisPage(key: state.pageKey, child: const HelpScreen()),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
