import '../../../core/domain/result.dart';
import '../domain/business_settings_models.dart';

final class FakeBusinessSettingsRepository
    implements BusinessSettingsRepository {
  const FakeBusinessSettingsRepository();

  @override
  BusinessSettingsSnapshot loadSettings() => const BusinessSettingsSnapshot(
    address: 'Jr. 28 de Julio 240, Ayacucho, Perú',
    fulfillmentModesLabel: 'Recojo en tienda · Delivery zona urbana Ayacucho',
    timezone: 'America/Lima',
    hours: [
      BusinessHoursEntry(
        daysLabel: 'Lunes a viernes',
        hoursLabel: '12:00 – 22:00',
      ),
      BusinessHoursEntry(
        daysLabel: 'Sábado y domingo',
        hoursLabel: '12:00 – 23:00',
      ),
    ],
    faqs: [
      BusinessFaqEntry(
        id: 'faq-1',
        question: '¿Aceptan Yape o Plin?',
        answer:
            'Sí, mediante enlace de pago verificado o conciliación manual confirmada por el local.',
      ),
      BusinessFaqEntry(
        id: 'faq-2',
        question: '¿Cuánto demora el recojo?',
        answer: 'Aproximadamente 15 a 20 minutos tras confirmar el pedido.',
      ),
    ],
  );

  @override
  Future<Result<BusinessSettingsSnapshot>> fetchSettings(
    String businessId,
  ) async => Success(loadSettings());

  @override
  Future<Result<BusinessSettingsSnapshot>> saveBusinessProfile({
    required String businessId,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
    required List<BusinessHoursEntry> hours,
  }) async {
    final modes = [
      if (supportsPickup) 'Recojo en tienda',
      if (supportsDelivery) 'Delivery local',
    ].join(' · ');
    return Success(
      loadSettings().copyWith(
        address: address.trim(),
        supportsPickup: supportsPickup,
        supportsDelivery: supportsDelivery,
        fulfillmentModesLabel: modes.isEmpty ? 'Sin modalidad activa' : modes,
        hours: hours,
      ),
    );
  }

  @override
  Future<Result<BusinessFaqEntry>> upsertFaq({
    required String businessId,
    String? faqId,
    required String question,
    required String answer,
  }) async {
    return Success(
      BusinessFaqEntry(
        id: faqId ?? 'faq-demo-${DateTime.now().millisecondsSinceEpoch}',
        question: question.trim(),
        answer: answer.trim(),
      ),
    );
  }

  @override
  Future<Result<void>> deleteFaq({
    required String businessId,
    required String faqId,
  }) async => const Success(null);

  @override
  Future<Result<List<SalesSeriesPoint>>> fetchSalesSeries({
    required String businessId,
    required bool monthly,
  }) async => const Success([]);
}
