import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_motion.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../application/conversations_controller.dart';
import '../domain/conversation_models.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  ConversationState? _selectedFilter;
  double _filterDirection = 1;
  String _searchQuery = '';
  final _search = TextEditingController();

  void _selectFilter(ConversationState? next) {
    if (next == _selectedFilter) return;
    HapticFeedback.selectionClick();
    final oldIdx = _selectedFilter == null ? -1 : _selectedFilter!.index;
    final newIdx = next == null ? -1 : next.index;
    setState(() {
      _filterDirection = newIdx >= oldIdx ? 1 : -1;
      _selectedFilter = next;
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final threads = ref.watch(conversationsProvider);
    final query = _searchQuery.trim().toLowerCase();
    final filter = _selectedFilter;
    final filtered = filter == null && query.isEmpty
        ? threads
        : threads.where((thread) {
            if (filter != null && thread.state != filter) return false;
            return query.isEmpty ||
                thread.customerName.toLowerCase().contains(query) ||
                thread.lastMessagePreview.toLowerCase().contains(query);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Conversaciones',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              textInputAction: TextInputAction.search,
              controller: _search,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Buscar cliente o mensaje',
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          _search.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(LucideIcons.x, size: 18),
                      ),
                prefixIcon: const Icon(LucideIcons.search, size: 18),
              ),
            ),
          ),
          FilterRow(
            children: [
              FilterChip(
                label: const Text('Todas'),
                selected: _selectedFilter == null,
                onSelected: (_) => _selectFilter(null),
              ),
              FilterChip(
                label: const Text('En espera'),
                selected: _selectedFilter == ConversationState.humanHandoff,
                onSelected: (_) =>
                    _selectFilter(ConversationState.humanHandoff),
              ),
              FilterChip(
                label: const Text('Bot'),
                selected: _selectedFilter == ConversationState.botActive,
                onSelected: (_) => _selectFilter(ConversationState.botActive),
              ),
              FilterChip(
                label: const Text('Cerradas'),
                selected: _selectedFilter == ConversationState.closed,
                onSelected: (_) => _selectFilter(ConversationState.closed),
              ),
            ],
          ),
          Expanded(
            child: MotionContentSwitch(
              switchKey: (_selectedFilter, filtered.isEmpty),
              direction: _filterDirection,
              child: filtered.isEmpty
                  ? const StateFeedbackView(
                      kind: ViewStateKind.empty,
                      title: 'Sin conversaciones coincidentes',
                      description:
                          'Cambia el filtro o espera nuevas consultas en la bandeja.',
                    )
                  : ListView.separated(
                      key: ValueKey(_selectedFilter),
                      cacheExtent: 480,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final thread = filtered[index];
                        final (
                          IconData icon,
                          BadgeTone tone,
                        ) = switch (thread.state) {
                          ConversationState.botActive => (
                            LucideIcons.bot,
                            BadgeTone.info,
                          ),
                          ConversationState.humanHandoff => (
                            LucideIcons.headset,
                            BadgeTone.warning,
                          ),
                          ConversationState.closed => (
                            LucideIcons.circleCheck,
                            BadgeTone.neutral,
                          ),
                        };

                        return MotionEntrance(
                          key: ValueKey(thread.id),
                          index: index,
                          child: TactileCard(
                            borderColor: thread.unreadCount > 0
                                ? Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: .25)
                                : null,
                            onTap: () => context.push(
                              AppRoutes.conversationDetail(thread.id),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Hero(
                                  tag: 'chat-avatar-${thread.id}',
                                  child: InitialsAvatar(
                                    name: thread.customerName,
                                    radius: 24,
                                    tone: tone,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              thread.customerName,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight:
                                                        thread.unreadCount > 0
                                                        ? FontWeight.w800
                                                        : FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            thread.lastActivityLabel,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          if (thread.unreadCount > 0) ...[
                                            const SizedBox(width: 6),
                                            Badge(
                                              label: Text(
                                                '${thread.unreadCount}',
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        thread.lastMessagePreview,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          StatusBadge(
                                            label: thread.state.displayLabel,
                                            icon: icon,
                                            tone: tone,
                                          ),
                                          Text(
                                            thread.maskedContact,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
