import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/application/auth_controller.dart';
import '../../automation/application/automation_controller.dart';
import '../../automation/domain/automation_engine.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/application/catalog_controller.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../orders/application/orders_controller.dart';
import '../../settings/application/settings_providers.dart';
import '../domain/conversation_models.dart';
import 'conversation_use_cases.dart';

class ConversationsController extends Notifier<List<ConversationThread>> {
  static const _toggleUseCase = ToggleConversationAutomationUseCase();
  static const _automationEngine = DeterministicAutomationEngine();

  final Map<String, ({CatalogProduct product, int quantity})> _pendingDrafts =
      {};

  @override
  List<ConversationThread> build() {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);
    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }
    return ref.read(conversationRepositoryProvider).loadThreads();
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    final res = await ref
        .read(conversationRepositoryProvider)
        .fetchThreads(businessId);
    res.fold(onSuccess: (threads) => state = threads, onFailure: (_) {});
  }

  Result<ConversationThread> toggleAutomation(String threadId) {
    final result = _toggleUseCase.execute(threads: state, threadId: threadId);
    return result.fold(
      onSuccess: (updated) {
        state = [
          for (final thread in state)
            if (thread.id == threadId) updated else thread,
        ];
        final businessId = ref.read(authSessionProvider)?.businessId ?? '';
        if (ref.read(appConfigProvider).usesRemoteBackend &&
            businessId.isNotEmpty) {
          unawaited(
            ref
                .read(conversationRepositoryProvider)
                .updateStateRemote(
                  businessId: businessId,
                  threadId: threadId,
                  state: updated.state,
                ),
          );
        }
        return Success(updated);
      },
      onFailure: Failure.new,
    );
  }

  Result<ConversationThread> sendManualReply(String threadId, String body) {
    final sendUseCase = SendManualReplyUseCase(
      ref.read(channelGatewayProvider),
    );
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';

    final result = sendUseCase.execute(
      threads: state,
      businessId: businessId,
      threadId: threadId,
      body: body,
    );

    return result.fold(
      onSuccess: (updated) {
        state = [
          for (final thread in state)
            if (thread.id == threadId) updated else thread,
        ];
        if (ref.read(appConfigProvider).usesRemoteBackend &&
            businessId.isNotEmpty) {
          unawaited(
            ref
                .read(conversationRepositoryProvider)
                .sendOperatorMessageRemote(
                  businessId: businessId,
                  threadId: threadId,
                  body: body,
                ),
          );
        }
        return Success(updated);
      },
      onFailure: Failure.new,
    );
  }

  /// Simulador de cliente (solo entorno DEMO local).
  Result<AutomationDecision?> simulateCustomerInbound(
    String threadId,
    String customerMessage,
  ) {
    final trimmed = customerMessage.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Escribe un mensaje de cliente para simular.'),
      );
    }

    final match = state.where((t) => t.id == threadId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Conversación no encontrada.'));
    }

    var thread = match.first;
    final inboundMsg = ChatMessage(
      id: 'sim-in-${thread.messages.length + 1}',
      direction: MessageDirection.inbound,
      body: trimmed,
      timeLabel: 'Ahora',
    );
    thread = thread.copyWith(
      lastMessagePreview: trimmed,
      lastActivityLabel: 'Ahora',
      unreadCount: thread.unreadCount + 1,
      messages: [...thread.messages, inboundMsg],
    );

    final automationConfig = ref.read(automationConfigProvider);
    if (!automationConfig.enabled ||
        thread.state != ConversationState.botActive) {
      _replaceThread(thread);
      return const Success(null);
    }

    final quotaCheck = ref
        .read(billingSnapshotProvider.notifier)
        .consumeAutoReply();
    if (quotaCheck.isFailure) {
      thread = thread.copyWith(state: ConversationState.humanHandoff);
      _replaceThread(thread);
      return Failure(quotaCheck.errorOrNull!);
    }

    final session = ref.read(authSessionProvider);
    final catalog = ref.read(catalogProvider);
    final settings = ref.read(businessSettingsProvider);
    final pendingDraft = _pendingDrafts[threadId];

    final decision = _automationEngine.evaluate(
      inboundText: trimmed,
      businessName: session?.businessName ?? 'Sabor Huamanga (DEMO)',
      products: catalog.products,
      settings: settings,
      config: automationConfig,
      pendingDraftProduct: pendingDraft?.product,
      pendingDraftQuantity: pendingDraft?.quantity ?? 1,
    );

    var botReplyBody = decision.replyText;

    if (decision.matchedProduct != null &&
        decision.matchedProduct!.available &&
        !decision.shouldConfirmDraftOrder) {
      _pendingDrafts[threadId] = (
        product: decision.matchedProduct!,
        quantity: decision.matchedQuantity,
      );
    }

    if (decision.shouldConfirmDraftOrder && decision.matchedProduct != null) {
      final orderOutcome = ref
          .read(ordersProvider.notifier)
          .createOrder(
            customerName: thread.customerName,
            fulfillmentType: decision.fulfillmentType,
            product: decision.matchedProduct!,
            quantity: decision.matchedQuantity,
          );
      _pendingDrafts.remove(threadId);
      orderOutcome.fold(
        onSuccess: (order) {
          botReplyBody =
              '${decision.replyText}\nCódigo: ${order.code} · Ref: ${order.payment.reference}.';
        },
        onFailure: (error) {
          botReplyBody =
              'No se pudo registrar el pedido automáticamente (${error.userMessage}). '
              'Derivé tu solicitud a un operador.';
        },
      );
    }

    final botMsg = ChatMessage(
      id: 'sim-bot-${thread.messages.length + 1}',
      direction: MessageDirection.outboundBot,
      body: botReplyBody,
      timeLabel: 'Ahora',
    );

    final updatedThread = thread.copyWith(
      state: decision.requiresHumanHandoff
          ? ConversationState.humanHandoff
          : ConversationState.botActive,
      lastMessagePreview: botReplyBody,
      lastActivityLabel: 'Ahora',
      unreadCount: decision.requiresHumanHandoff ? thread.unreadCount : 0,
      messages: [...thread.messages, botMsg],
    );
    _replaceThread(updatedThread);

    return Success(decision);
  }

  void _replaceThread(ConversationThread updated) {
    state = [
      for (final item in state)
        if (item.id == updated.id) updated else item,
    ];
  }
}

final conversationsProvider =
    NotifierProvider<ConversationsController, List<ConversationThread>>(
      ConversationsController.new,
    );
