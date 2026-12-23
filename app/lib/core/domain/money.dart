/// Value Object inmutable para importes monetarios en unidades menores (céntimos).
///
/// Garantiza aritmética exacta basada exclusivamente en enteros (`int`),
/// prohibiendo operaciones en punto flotante para precios y totales.
final class Money implements Comparable<Money> {
  const Money({required this.minorUnits, this.currencyCode = 'PEN'});

  const Money.pen(int minorUnits) : this(minorUnits: minorUnits);

  static const Money zeroPen = Money.pen(0);

  final int minorUnits;
  final String currencyCode;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(
      minorUnits: minorUnits + other.minorUnits,
      currencyCode: currencyCode,
    );
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(
      minorUnits: minorUnits - other.minorUnits,
      currencyCode: currencyCode,
    );
  }

  Money multiplyByQuantity(int quantity) {
    if (minorUnits < 0) {
      throw ArgumentError.value(
        minorUnits,
        'minorUnits',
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
    return Money(minorUnits: minorUnits * quantity, currencyCode: currencyCode);
  }

  String format() {
    final isNegative = minorUnits < 0;
    final absoluteMinor = minorUnits.abs();
    final major = absoluteMinor ~/ 100;
    final cents = absoluteMinor % 100;

    final symbol = currencyCode == 'PEN' ? 'S/' : currencyCode;
    final prefix = isNegative ? '-$symbol ' : '$symbol ';
    return '$prefix${_withThousandsSeparator(major)}.${cents.toString().padLeft(2, '0')}';
  }

  void _assertSameCurrency(Money other) {
    if (currencyCode != other.currencyCode) {
      throw ArgumentError(
        'No se pueden operar monedas distintas ($currencyCode vs ${other.currencyCode}).',
      );
    }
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

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Money &&
          other.minorUnits == minorUnits &&
          other.currencyCode == currencyCode;

  @override
  int get hashCode => Object.hash(minorUnits, currencyCode);

  @override
  String toString() => format();
}
