import '../domain/money.dart';

/// Fachada de formato monetario delegada al Value Object [Money].
///
/// Evita errores de precisión de punto flotante en precios y totales (PEN).
abstract final class MoneyFormatter {
  /// Formatea [minorUnits] (céntimos enteros) como soles peruanos, p. ej. `3990 -> "S/ 39.90"`.
  static String formatPen(int minorUnits) => Money.pen(minorUnits).format();

  /// Calcula el subtotal de una línea exclusivamente con aritmética entera.
  static int lineSubtotalMinor({
    required int unitPriceMinor,
    required int quantity,
  }) => Money.pen(unitPriceMinor).multiplyByQuantity(quantity).minorUnits;
}
