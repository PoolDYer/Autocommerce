import 'package:flutter/material.dart';

/// Firma de Inbly trazada en las coordenadas de la referencia de marca.
/// El mismo dibujo se exporta para el lanzador y el arranque de Android.
class InblyLogo extends StatelessWidget {
  const InblyLogo({
    this.width = 132,
    this.symbolOnly = false,
    this.reversed,
    super.key,
  });
  const InblyLogo.symbol({this.width = 42, this.reversed, super.key})
    : symbolOnly = true;
  final double width;
  final bool symbolOnly;
  final bool? reversed;

  @override
  Widget build(BuildContext context) {
    final lightInk =
        reversed ?? Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      image: true,
      label: 'Inbly',
      child: SizedBox(
        width: width,
        child: AspectRatio(
          aspectRatio: symbolOnly ? 1 : InblyPainter.ratio,
          child: CustomPaint(
            painter: InblyPainter(symbolOnly: symbolOnly, reversed: lightInk),
          ),
        ),
      ),
    );
  }
}

class InblyPainter extends CustomPainter {
  const InblyPainter({
    this.symbolOnly = false,
    this.reversed = false,
    this.monochrome = false,
  });
  final bool symbolOnly, reversed, monochrome;
  static const ratio = 1798 / 618;

  static final _monogram = Path()
    ..addOval(const Rect.fromLTWH(211, 66, 137, 137))
    ..moveTo(201, 291)
    ..cubicTo(201, 192, 348, 192, 348, 291)
    ..lineTo(348, 474)
    ..cubicTo(348, 503, 367, 521, 397, 521)
    ..lineTo(526, 521)
    ..cubicTo(546, 521, 559, 534, 560, 554)
    ..cubicTo(603, 553, 637, 516, 637, 467)
    ..cubicTo(637, 419, 605, 380, 558, 380)
    ..lineTo(400, 380)
    ..cubicTo(382, 380, 371, 370, 371, 352)
    ..lineTo(371, 163)
    ..cubicTo(440, 163, 484, 198, 489, 261)
    ..lineTo(567, 261)
    ..cubicTo(685, 261, 770, 351, 770, 457)
    ..cubicTo(770, 569, 684, 653, 567, 653)
    ..lineTo(392, 653)
    ..cubicTo(284, 653, 201, 572, 201, 465)
    ..close();

  static final _letters = Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(864, 222, 960, 580),
        const Radius.circular(34),
      ),
    )
    ..moveTo(987, 340)
    ..quadraticBezierTo(987, 306, 1022, 306)
    ..lineTo(1041, 306)
    ..quadraticBezierTo(1067, 306, 1075, 331)
    ..cubicTo(1093, 311, 1122, 300, 1151, 300)
    ..cubicTo(1221, 300, 1257, 346, 1257, 421)
    ..lineTo(1257, 545)
    ..quadraticBezierTo(1257, 580, 1222, 580)
    ..lineTo(1203, 580)
    ..quadraticBezierTo(1169, 580, 1169, 545)
    ..lineTo(1169, 427)
    ..cubicTo(1169, 397, 1152, 380, 1124, 380)
    ..cubicTo(1094, 380, 1076, 400, 1076, 431)
    ..lineTo(1076, 545)
    ..quadraticBezierTo(1076, 580, 1042, 580)
    ..lineTo(1022, 580)
    ..quadraticBezierTo(987, 580, 987, 545)
    ..close()
    ..moveTo(1282, 232)
    ..quadraticBezierTo(1282, 198, 1316, 198)
    ..lineTo(1336, 198)
    ..quadraticBezierTo(1370, 198, 1370, 232)
    ..lineTo(1370, 329)
    ..cubicTo(1390, 310, 1415, 300, 1445, 300)
    ..cubicTo(1520, 300, 1579, 360, 1579, 444)
    ..cubicTo(1579, 524, 1521, 586, 1444, 586)
    ..cubicTo(1410, 586, 1383, 575, 1361, 552)
    ..quadraticBezierTo(1357, 580, 1328, 580)
    ..lineTo(1316, 580)
    ..quadraticBezierTo(1282, 580, 1282, 546)
    ..close()
    ..addOval(const Rect.fromLTRB(1368, 379, 1492, 507))
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(1598, 198, 1687, 580),
        const Radius.circular(34),
      ),
    )
    ..moveTo(1704, 343)
    ..cubicTo(1694, 322, 1705, 305, 1729, 305)
    ..lineTo(1759, 305)
    ..quadraticBezierTo(1781, 305, 1791, 328)
    ..lineTo(1848, 459)
    ..lineTo(1906, 327)
    ..quadraticBezierTo(1915, 305, 1938, 305)
    ..lineTo(1968, 305)
    ..cubicTo(1992, 305, 2004, 322, 1993, 344)
    ..lineTo(1869, 619)
    ..cubicTo(1850, 660, 1817, 682, 1778, 682)
    ..cubicTo(1749, 682, 1729, 669, 1729, 646)
    ..cubicTo(1729, 629, 1737, 621, 1755, 614)
    ..cubicTo(1779, 606, 1794, 592, 1802, 569)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / (symbolOnly ? 588 : 1798);
    canvas.save();
    canvas.scale(scale);
    canvas.translate(symbolOnly ? -191.5 : -200, symbolOnly ? -65.5 : -65);
    final paint = Paint()..color = Colors.white;
    if (!monochrome) {
      paint.shader = LinearGradient(
        begin: const Alignment(.34, -1),
        end: const Alignment(-.45, 1),
        colors: reversed
            ? const [Color(0xFF87F4C4), Color(0xFF42D5A3), Color(0xFF1DAE9D)]
            : const [Color(0xFF19996D), Color(0xFF0D725C), Color(0xFF004344)],
      ).createShader(const Rect.fromLTRB(201, 66, 770, 653));
    }
    canvas.drawPath(_monogram, paint);
    if (!symbolOnly) {
      paint
        ..shader = null
        ..color = reversed || monochrome
            ? const Color(0xFFF1FCF7)
            : const Color(0xFF0E2628);
      canvas.drawPath(_letters, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(InblyPainter old) =>
      old.symbolOnly != symbolOnly ||
      old.reversed != reversed ||
      old.monochrome != monochrome;
}
