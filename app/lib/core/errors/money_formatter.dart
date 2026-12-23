/// Utilidad de formato monetario basada exclusivamente en enteros (céntimos).
///
/// Evita errores de precisión de punto flotante en precios y totales (PEN).
abstract final class MoneyFormatter {
  /// Formatea [minorUnits] (céntimos enteros) como soles peruanos, p. ej. `3990 -> "S/ 39.90"`.
  static String formatPen(int minorUnits) {
    final isNegative = minorUnits < 0;
    final absoluteMinor = minorUnits.abs();
    final soles = absoluteMinor ~/ 100;
    final cents = absoluteMinor % 100;

    final solesFormatted = _withThousandsSeparator(soles);
    final centsFormatted = cents.toString().padLeft(2, '0');
    final prefix = isNegative ? '-S/ ' : 'S/ ';

    return '$prefix$solesFormatted.$centsFormatted';
  }

  /// Calcula el subtotal de una línea exclusivamente con aritmética entera.
  static int lineSubtotalMinor({
    required int unitPriceMinor,
    required int quantity,
  }) {
    if (unitPriceMinor < 0) {
      throw ArgumentError.value(
        unitPriceMinor,
        'unitPriceMinor',
        'El precio unitario no puede ser negativo.',
      );
    }
    if (quantity <= 0) {
      throw ArgumentError.value(
        quantity,
        'quantity',
        'La cantidad debe ser mayor a cero.',
      );
    }
    return unitPriceMinor * quantity;
  }

  static String _withThousandsSeparator(int value) {
    final digits = value.toString();
    if (digits.length <= 3) {
      return digits;
    }

    final buffer = StringBuffer();
    final remainder = digits.length % 3;
    if (remainder > 0) {
      buffer.write(digits.substring(0, remainder));
      if (digits.length > remainder) {
        buffer.write(',');
      }
    }

    for (var i = remainder; i < digits.length; i += 3) {
      buffer.write(digits.substring(i, i + 3));
      if (i + 3 < digits.length) {
        buffer.write(',');
      }
    }

    return buffer.toString();
  }
}
