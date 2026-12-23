enum ConversationState {
  botActive,
  humanHandoff,
  closed;

  String get displayLabel => switch (this) {
    ConversationState.botActive => 'Asistente activo',
    ConversationState.humanHandoff => 'Requiere operador',
    ConversationState.closed => 'Cerrada',
  };
}

enum MessageDirection { inbound, outboundBot, outboundOperator }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.direction,
    required this.body,
    required this.timeLabel,
  });

  final String id;
  final MessageDirection direction;
  final String body;
  final String timeLabel;
}

class ConversationThread {
  const ConversationThread({
    required this.id,
    required this.customerName,
    required this.maskedContact,
    required this.channelLabel,
    required this.state,
    required this.lastMessagePreview,
    required this.lastActivityLabel,
    required this.unreadCount,
    required this.messages,
  });

  final String id;
  final String customerName;
  final String maskedContact;
  final String channelLabel;
  final ConversationState state;
  final String lastMessagePreview;
  final String lastActivityLabel;
  final int unreadCount;
  final List<ChatMessage> messages;

  ConversationThread copyWith({
    ConversationState? state,
    String? lastMessagePreview,
    String? lastActivityLabel,
    int? unreadCount,
    List<ChatMessage>? messages,
  }) {
    return ConversationThread(
      id: id,
      customerName: customerName,
      maskedContact: maskedContact,
      channelLabel: channelLabel,
      state: state ?? this.state,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastActivityLabel: lastActivityLabel ?? this.lastActivityLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      messages: messages ?? this.messages,
    );
  }
}

abstract interface class ConversationRepository {
  List<ConversationThread> loadThreads();
}
