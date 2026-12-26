import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_module_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../../auth/application/auth_controller.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/domain/order_models.dart';
import '../../payments/domain/payment_models.dart';
import '../domain/business_settings_models.dart';

class BusinessSettingsController extends Notifier<BusinessSettingsSnapshot> {
  @override
  BusinessSettingsSnapshot build() {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authSessionProvider);
    if (config.usesRemoteBackend &&
        session != null &&
        session.businessId.isNotEmpty) {
      unawaited(refresh());
    }
    return ref.read(businessSettingsRepositoryProvider).loadSettings();
  }

  Future<void> refresh() async {
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (businessId.isEmpty) return;
    final res = await ref
        .read(businessSettingsRepositoryProvider)
        .fetchSettings(businessId);
    res.fold(onSuccess: (snap) => state = snap, onFailure: (_) {});
  }

  Future<Result<BusinessSettingsSnapshot>> saveProfile({
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
    required List<BusinessHoursEntry> hours,
  }) async {
    final trimmedAddress = address.trim();
    if (trimmedAddress.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa la dirección comercial de tu negocio.'),
      );
    }
    final businessId =
        ref.read(authSessionProvider)?.businessId ?? 'biz-ayacucho-demo-01';
    final res = await ref
        .read(businessSettingsRepositoryProvider)
        .saveBusinessProfile(
          businessId: businessId,
          address: trimmedAddress,
          supportsPickup: supportsPickup,
          supportsDelivery: supportsDelivery,
          hours: hours,
        );
    res.fold(
      onSuccess: (updated) {
        state = state.copyWith(
          address: updated.address,
          supportsPickup: updated.supportsPickup,
          supportsDelivery: updated.supportsDelivery,
          fulfillmentModesLabel: updated.fulfillmentModesLabel,
          hours: updated.hours,
        );
      },
      onFailure: (_) {},
    );
    return res;
  }

  Result<BusinessSettingsSnapshot> addFaq({
    required String question,
    required String answer,
  }) {
    final q = question.trim();
    final a = answer.trim();
    if (q.isEmpty || a.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa pregunta y respuesta para el FAQ.'),
      );
    }

    final entry = BusinessFaqEntry(
      id: 'faq-${DateTime.now().millisecondsSinceEpoch}',
      question: q,
      answer: a,
    );
    final updated = state.copyWith(faqs: [entry, ...state.faqs]);
    state = updated;

    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      unawaited(
        ref
            .read(businessSettingsRepositoryProvider)
            .upsertFaq(businessId: businessId, question: q, answer: a)
            .then((_) => refresh()),
      );
    }
    return Success(updated);
  }

  Future<Result<BusinessSettingsSnapshot>> updateFaq({
    required int index,
    required String question,
    required String answer,
  }) async {
    final q = question.trim();
    final a = answer.trim();
    if (q.isEmpty || a.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa pregunta y respuesta para el FAQ.'),
      );
    }
    if (index < 0 || index >= state.faqs.length) {
      return const Failure(NotFoundAppError('FAQ no encontrado.'));
    }

    final existing = state.faqs[index];
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty) {
      final res = await ref
          .read(businessSettingsRepositoryProvider)
          .upsertFaq(
            businessId: businessId,
            faqId: existing.id,
            question: q,
            answer: a,
          );
      if (res.isFailure) return Failure(res.errorOrNull!);
    }

    final nextFaqs = [...state.faqs];
    nextFaqs[index] = BusinessFaqEntry(id: existing.id, question: q, answer: a);
    final updated = state.copyWith(faqs: nextFaqs);
    state = updated;
    return Success(updated);
  }

  Future<Result<void>> deleteFaq(int index) async {
    if (index < 0 || index >= state.faqs.length) {
      return const Failure(NotFoundAppError('FAQ no encontrado.'));
    }
    final existing = state.faqs[index];
    final businessId = ref.read(authSessionProvider)?.businessId ?? '';
    if (ref.read(appConfigProvider).usesRemoteBackend &&
        businessId.isNotEmpty &&
        existing.id != null) {
      final res = await ref
          .read(businessSettingsRepositoryProvider)
          .deleteFaq(businessId: businessId, faqId: existing.id!);
      if (res.isFailure) return res;
    }
    final nextFaqs = [...state.faqs]..removeAt(index);
    state = state.copyWith(faqs: nextFaqs);
    return const Success(null);
  }
}

final businessSettingsProvider =
    NotifierProvider<BusinessSettingsController, BusinessSettingsSnapshot>(
      BusinessSettingsController.new,
    );

/// Caso de uso / Read Model para calcular reportes de ventas y exportar CSV sin lógica en UI.
final class BuildSalesReportUseCase {
  const BuildSalesReportUseCase();

  SalesReportSummary execute(List<OrderRecord> orders) {
    final verifiedSales = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.verified ||
              o.payment.state == PaymentState.reconciledManually,
        )
        .fold<Money>(Money.zeroPen, (sum, o) => sum + o.totalMoney);

    final pendingPaymentsAmount = orders
        .where(
          (o) =>
              o.payment.state == PaymentState.pending ||
              o.payment.state == PaymentState.manualReview,
        )
        .fold<Money>(Money.zeroPen, (sum, o) => sum + o.totalMoney);

    return SalesReportSummary(
      verifiedSales: verifiedSales,
      pendingPaymentsAmount: pendingPaymentsAmount,
      totalOrdersCount: orders.length,
    );
  }

  String buildOrdersCsv(List<OrderRecord> orders) {
    String escape(String value) {
      final clean = value.replaceAll('"', '""');
      return '"$clean"';
    }

    final buffer = StringBuffer()
      ..writeln(
        'Codigo,Cliente,Modalidad,EstadoPedido,EstadoPago,ReferenciaPago,TotalPEN,Fecha',
      );
    for (final order in orders) {
      final totalPen = (order.totalMinor / 100).toStringAsFixed(2);
      buffer.writeln(
        [
          escape(order.code),
          escape(order.customerName),
          escape(order.fulfillmentType),
          escape(order.state.displayLabel),
          escape(order.payment.state.displayLabel),
          escape(order.payment.reference),
          totalPen,
          escape(order.updatedAtLabel),
        ].join(','),
      );
    }
    return buffer.toString();
  }
}

final salesReportProvider = Provider<SalesReportSummary>((ref) {
  final orders = ref.watch(ordersProvider);
  return const BuildSalesReportUseCase().execute(orders);
});

final remoteSalesSeriesProvider =
    FutureProvider.family<List<SalesSeriesPoint>, bool>((ref, monthly) async {
      final config = ref.watch(appConfigProvider);
      final session = ref.watch(authSessionProvider);
      if (!config.usesRemoteBackend ||
          session == null ||
          session.businessId.isEmpty) {
        return const [];
      }
      final res = await ref
          .read(businessSettingsRepositoryProvider)
          .fetchSalesSeries(businessId: session.businessId, monthly: monthly);
      return res.fold(onSuccess: (s) => s, onFailure: (_) => const []);
    });
