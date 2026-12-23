import '../../../core/domain/result.dart';

/// Puerto de canal de mensajería oficial (Secciones 10 y 19 — Fake / WhatsApp Cloud API).
abstract interface class ChannelGateway {
  String get providerName;
  bool get isSimulated;

  Result<String> sendReply({
    required String businessId,
    required String threadId,
    required String body,
  });
}
