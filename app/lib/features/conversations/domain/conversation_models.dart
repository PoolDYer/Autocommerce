import '../../../core/domain/result.dart';

enum ConversationState {
  botActive,
  humanHandoff,
  closed;

  String get displayLabel => switch (this) {
    ConversationState.botActive => 'Asistente activo',
    ConversationState.humanHandoff => 'Requiere operador',
    ConversationState.closed => 'Cerrada',
  };

  String get wireValue => switch (this) {
    ConversationState.botActive => 'bot_active',
    ConversationState.humanHandoff => 'human_handoff',
    ConversationState.closed => 'closed',
  };

  static ConversationState fromWireValue(String raw) => switch (raw) {
    'bot_active' => ConversationState.botActive,
    'human_handoff' => ConversationState.humanHandoff,
    'closed' => ConversationState.closed,
    _ => ConversationState.humanHandoff,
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
    this.windowExpiresAtUtc,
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
  final DateTime? windowExpiresAtUtc;

  bool get isServiceWindowOpen =>
      windowExpiresAtUtc == null ||
      windowExpiresAtUtc!.isAfter(DateTime.now().toUtc());

  ConversationThread copyWith({
    ConversationState? state,
    String? lastMessagePreview,
    String? lastActivityLabel,
    int? unreadCount,
    List<ChatMessage>? messages,
    DateTime? windowExpiresAtUtc,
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
      windowExpiresAtUtc: windowExpiresAtUtc ?? this.windowExpiresAtUtc,
    );
  }
}

abstract interface class ConversationRepository {
  List<ConversationThread> loadThreads();

  Future<Result<List<ConversationThread>>> fetchThreads(String businessId);

  Future<Result<void>> updateStateRemote({
    required String businessId,
    required String threadId,
    required ConversationState state,
  });

  Future<Result<void>> sendOperatorMessageRemote({
    required String businessId,
    required String threadId,
    required String body,
  });
}
