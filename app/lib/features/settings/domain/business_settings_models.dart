import '../../../core/domain/money.dart';

class BusinessHoursEntry {
  const BusinessHoursEntry({required this.daysLabel, required this.hoursLabel});

  final String daysLabel;
  final String hoursLabel;
}

class BusinessFaqEntry {
  const BusinessFaqEntry({required this.question, required this.answer});

  final String question;
  final String answer;
}

class BusinessSettingsSnapshot {
  const BusinessSettingsSnapshot({
    required this.address,
    required this.fulfillmentModesLabel,
    required this.timezone,
    required this.hours,
    required this.faqs,
  });

  final String address;
  final String fulfillmentModesLabel;
  final String timezone;
  final List<BusinessHoursEntry> hours;
  final List<BusinessFaqEntry> faqs;
}

/// Modelo de lectura agregado de reportes comerciales (CQRS / Read Model).
class SalesReportSummary {
  const SalesReportSummary({
    required this.verifiedSales,
    required this.pendingPaymentsAmount,
    required this.totalOrdersCount,
  });

  final Money verifiedSales;
  final Money pendingPaymentsAmount;
  final int totalOrdersCount;
}

/// Puerto de configuración del negocio (horarios, dirección, FAQ).
abstract interface class BusinessSettingsRepository {
  BusinessSettingsSnapshot loadSettings();
}
