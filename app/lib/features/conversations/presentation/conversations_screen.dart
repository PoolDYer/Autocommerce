import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/fake_conversation_repository.dart';
import '../domain/conversation_models.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  ConversationState? _selectedFilter;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final threads = ref.watch(conversationsProvider);
    final filtered = threads.where((thread) {
      final matchesFilter =
          _selectedFilter == null || thread.state == _selectedFilter;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          thread.customerName.toLowerCase().contains(q) ||
          thread.lastMessagePreview.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Conversaciones')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: const InputDecoration(
                hintText: 'Buscar por cliente o mensaje...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                FilterChip(
                  label: const Text('Todas'),
                  selected: _selectedFilter == null,
                  onSelected: (_) => setState(() => _selectedFilter = null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Pendientes operador'),
                  selected: _selectedFilter == ConversationState.humanHandoff,
                  onSelected: (_) => setState(
                    () => _selectedFilter = ConversationState.humanHandoff,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Asistente activo'),
                  selected: _selectedFilter == ConversationState.botActive,
                  onSelected: (_) => setState(
                    () => _selectedFilter = ConversationState.botActive,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Cerradas'),
                  selected: _selectedFilter == ConversationState.closed,
                  onSelected: (_) => setState(
                    () => _selectedFilter = ConversationState.closed,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const StateFeedbackView(
                    kind: ViewStateKind.empty,
                    title: 'Sin conversaciones coincidentes',
                    description:
                        'Cambia el filtro o espera nuevas consultas en la bandeja.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final thread = filtered[index];
                      final (
                        IconData icon,
                        BadgeTone tone,
                      ) = switch (thread.state) {
                        ConversationState.botActive => (
                          Icons.smart_toy_outlined,
                          BadgeTone.info,
                        ),
                        ConversationState.humanHandoff => (
                          Icons.support_agent_outlined,
                          BadgeTone.warning,
                        ),
                        ConversationState.closed => (
                          Icons.check_circle_outline,
                          BadgeTone.neutral,
                        ),
                      };

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => context.push(
                            AppRoutes.conversationDetail(thread.id),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        thread.customerName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      thread.lastActivityLabel,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    if (thread.unreadCount > 0) ...[
                                      const SizedBox(width: 8),
                                      Badge(
                                        label: Text('${thread.unreadCount}'),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  thread.lastMessagePreview,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    StatusBadge(
                                      label: thread.state.displayLabel,
                                      icon: icon,
                                      tone: tone,
                                    ),
                                    const Spacer(),
                                    Text(
                                      thread.maskedContact,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
