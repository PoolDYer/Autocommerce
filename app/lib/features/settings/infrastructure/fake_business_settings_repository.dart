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
        question: '¿Aceptan Yape o Plin?',
        answer:
            'Sí, mediante enlace de pago verificado o conciliación manual confirmada por el local.',
      ),
      BusinessFaqEntry(
        question: '¿Cuánto demora el recojo?',
        answer: 'Aproximadamente 15 a 20 minutos tras confirmar el pedido.',
      ),
    ],
  );
}
