import 'package:autocommerce/core/config/app_config.dart';
import 'package:autocommerce/core/errors/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter', () {
    test('formats PEN amounts from integer minor units accurately', () {
      expect(MoneyFormatter.formatPen(0), 'S/ 0.00');
      expect(MoneyFormatter.formatPen(5), 'S/ 0.05');
      expect(MoneyFormatter.formatPen(3990), 'S/ 39.90');
      expect(MoneyFormatter.formatPen(37990), 'S/ 379.90');
      expect(MoneyFormatter.formatPen(119700), 'S/ 1,197.00');
      expect(MoneyFormatter.formatPen(-1550), '-S/ 15.50');
    });

    test('computes integer line subtotals and validates inputs', () {
      expect(
        MoneyFormatter.lineSubtotalMinor(unitPriceMinor: 1800, quantity: 2),
        3600,
      );
      expect(
        () =>
            MoneyFormatter.lineSubtotalMinor(unitPriceMinor: -100, quantity: 1),
        throwsArgumentError,
      );
      expect(
        () =>
            MoneyFormatter.lineSubtotalMinor(unitPriceMinor: 1800, quantity: 0),
        throwsArgumentError,
      );
    });
  });

  group('AppConfig', () {
    test('defaults to local DEMO mode without secrets', () {
      final config = AppConfig.fromEnvironment();
      expect(config.environment, AppEnvironment.local);
      expect(config.isDemoMode, isTrue);
      expect(config.currencyCode, 'PEN');
      expect(config.timezone, 'America/Lima');
    });

    test('parses staging and prod environments', () {
      expect(AppEnvironment.fromName('staging'), AppEnvironment.staging);
      expect(AppEnvironment.fromName('prod'), AppEnvironment.prod);
      expect(AppEnvironment.fromName('unknown'), AppEnvironment.local);
    });
  });
}
