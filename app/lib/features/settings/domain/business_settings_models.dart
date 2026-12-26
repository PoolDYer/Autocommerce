import '../../../core/domain/money.dart';
import '../../../core/domain/result.dart';

class BusinessHoursEntry {
  const BusinessHoursEntry({required this.daysLabel, required this.hoursLabel});

  final String daysLabel;
  final String hoursLabel;
}

class BusinessFaqEntry {
  const BusinessFaqEntry({
    required this.question,
    required this.answer,
    this.id,
  });

  final String? id;
  final String question;
  final String answer;
}

class SalesSeriesPoint {
  const SalesSeriesPoint({required this.label, required this.amountMinor});

  final String label;
  final int amountMinor;
}

class BusinessSettingsSnapshot {
  const BusinessSettingsSnapshot({
    required this.address,
    required this.fulfillmentModesLabel,
    required this.timezone,
    required this.hours,
    required this.faqs,
    this.supportsPickup = true,
    this.supportsDelivery = true,
  });

  final String address;
  final String fulfillmentModesLabel;
  final String timezone;
  final List<BusinessHoursEntry> hours;
  final List<BusinessFaqEntry> faqs;
  final bool supportsPickup;
  final bool supportsDelivery;

  BusinessSettingsSnapshot copyWith({
    String? address,
    String? fulfillmentModesLabel,
    String? timezone,
    List<BusinessHoursEntry>? hours,
    List<BusinessFaqEntry>? faqs,
    bool? supportsPickup,
    bool? supportsDelivery,
  }) {
    return BusinessSettingsSnapshot(
      address: address ?? this.address,
      fulfillmentModesLabel:
          fulfillmentModesLabel ?? this.fulfillmentModesLabel,
      timezone: timezone ?? this.timezone,
      hours: hours ?? this.hours,
      faqs: faqs ?? this.faqs,
      supportsPickup: supportsPickup ?? this.supportsPickup,
      supportsDelivery: supportsDelivery ?? this.supportsDelivery,
    );
  }
}

/// Modelo de lectura agregado de reportes comerciales (CQRS / Read Model).
class SalesReportSummary {
  const SalesReportSummary({
    required this.verifiedSales,
    required this.pendingPaymentsAmount,
    required this.totalOrdersCount,
    this.dailySeries = const [],
    this.weeklySeries = const [],
  });

  final Money verifiedSales;
  final Money pendingPaymentsAmount;
  final int totalOrdersCount;
  final List<SalesSeriesPoint> dailySeries;
  final List<SalesSeriesPoint> weeklySeries;
}

/// Puerto de configuración del negocio (horarios, dirección, FAQ y series de ventas).
abstract interface class BusinessSettingsRepository {
  BusinessSettingsSnapshot loadSettings();

  Future<Result<BusinessSettingsSnapshot>> fetchSettings(String businessId);

  Future<Result<BusinessSettingsSnapshot>> saveBusinessProfile({
    required String businessId,
    required String address,
    required bool supportsPickup,
    required bool supportsDelivery,
    required List<BusinessHoursEntry> hours,
  });

  Future<Result<BusinessFaqEntry>> upsertFaq({
    required String businessId,
    String? faqId,
    required String question,
    required String answer,
  });

  Future<Result<void>> deleteFaq({
    required String businessId,
    required String faqId,
  });

  Future<Result<List<SalesSeriesPoint>>> fetchSalesSeries({
    required String businessId,
    required bool monthly,
  });
}
