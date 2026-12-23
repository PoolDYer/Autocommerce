import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/fake_conversation_repository.dart';
import '../domain/conversation_models.dart';

class ConversationDetailScreen extends ConsumerStatefulWidget {
  const ConversationDetailScreen({required this.threadId, super.key});

  final String threadId;

  @override
  ConsumerState<ConversationDetailScreen> createState() =>
      _ConversationDetailScreenState();
}

class _ConversationDetailScreenState
    extends ConsumerState<ConversationDetailScreen> {
  final _replyController = TextEditingController();

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final threads = ref.watch(conversationsProvider);
    final match = threads.where((t) => t.id == widget.threadId);
    if (match.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Conversación')),
        body: const StateFeedbackView(
          kind: ViewStateKind.empty,
          title: 'Conversación no encontrada',
          description:
              'La conversación solicitada no existe en este entorno DEMO.',
        ),
      );
    }

    final thread = match.first;
    final isBotActive = thread.state == ConversationState.botActive;
    final isClosed = thread.state == ConversationState.closed;
    final colorScheme = Theme.of(context).colorScheme;

    final (
      Color bannerBg,
      String bannerLabel,
      IconData bannerIcon,
      BadgeTone bannerTone,
    ) = switch (thread.state) {
      ConversationState.botActive => (
        AppColors.infoContainer,
        'Automatización activa · Responder manualmente pausará el bot',
        Icons.smart_toy_outlined,
        BadgeTone.info,
      ),
      ConversationState.humanHandoff => (
        AppColors.warningContainer,
        'Atención manual del operador activa',
        Icons.support_agent_outlined,
        BadgeTone.warning,
      ),
      ConversationState.closed => (
        colorScheme.surfaceContainerHighest,
        'Conversación cerrada · Responder o activar bot la reabrirá',
        Icons.check_circle_outline,
        BadgeTone.neutral,
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(thread.customerName, style: const TextStyle(fontSize: 16)),
            Text(
              '${thread.channelLabel} · ${thread.maskedContact}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () {
                ref
                    .read(conversationsProvider.notifier)
                    .toggleAutomation(thread.id);
              },
              icon: Icon(
                isBotActive
                    ? Icons.pause_circle_outline
                    : Icons.play_circle_outline,
              ),
              label: Text(
                isBotActive
                    ? 'Pausar bot'
                    : (isClosed ? 'Reabrir con bot' : 'Activar bot'),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: bannerBg,
            child: StatusBadge(
              label: bannerLabel,
              icon: bannerIcon,
              tone: bannerTone,
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: thread.messages.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final message = thread.messages[index];
                final isInbound = message.direction == MessageDirection.inbound;
                final senderLabel = switch (message.direction) {
                  MessageDirection.inbound => 'Cliente',
                  MessageDirection.outboundBot => 'Asistente automático',
                  MessageDirection.outboundOperator => 'Operador',
                };
                final bubbleColor = isInbound
                    ? colorScheme.surfaceContainerLowest
                    : colorScheme.primaryContainer;
                final bubbleTextColor = isInbound
                    ? colorScheme.onSurface
                    : colorScheme.onPrimaryContainer;

                return Align(
                  alignment: isInbound
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Card(
                      color: bubbleColor,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$senderLabel · ${message.timeLabel}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: bubbleTextColor,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              message.body,
                              style: TextStyle(color: bubbleTextColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      decoration: const InputDecoration(
                        hintText: 'Escribe una respuesta manual (DEMO)...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar respuesta DEMO',
                    onPressed: () {
                      ref
                          .read(conversationsProvider.notifier)
                          .sendManualReply(thread.id, _replyController.text);
                      _replyController.clear();
                    },
                    icon: const Icon(Icons.send_outlined),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
