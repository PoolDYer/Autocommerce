import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/config/app_config.dart';
import '../core/routing/app_routes.dart';
import '../features/conversations/application/conversations_controller.dart';
import '../features/conversations/domain/conversation_models.dart';
import '../shared/widgets/app_widgets.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final pendingHandoffs = ref
        .watch(conversationsProvider)
        .where((t) => t.state == ConversationState.humanHandoff)
        .length;

    return Scaffold(
      body: Column(
        children: [
          if (config.isDemoMode)
            DemoModeBanner(
              environmentLabel: config.environment.displayLabel,
              onOpenHelp: () => context.push(AppRoutes.help),
            ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: config.isDemoMode,
              child: navigationShell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            HapticFeedback.selectionClick();
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(LucideIcons.layoutDashboard, size: 21),
              selectedIcon: Icon(LucideIcons.layoutDashboard, size: 22),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: pendingHandoffs > 0,
                label: Text('$pendingHandoffs'),
                child: const Icon(LucideIcons.messageSquare, size: 21),
              ),
              selectedIcon: Badge(
                isLabelVisible: pendingHandoffs > 0,
                label: Text('$pendingHandoffs'),
                child: const Icon(LucideIcons.messageSquare, size: 22),
              ),
              label: 'Conversaciones',
            ),
            const NavigationDestination(
              icon: Icon(LucideIcons.receiptText, size: 21),
              selectedIcon: Icon(LucideIcons.receiptText, size: 22),
              label: 'Pedidos',
            ),
            const NavigationDestination(
              icon: Icon(LucideIcons.package, size: 21),
              selectedIcon: Icon(LucideIcons.package, size: 22),
              label: 'Catálogo',
            ),
            const NavigationDestination(
              icon: Icon(LucideIcons.store, size: 21),
              selectedIcon: Icon(LucideIcons.store, size: 22),
              label: 'Negocio',
            ),
          ],
        ),
      ),
    );
  }
}
