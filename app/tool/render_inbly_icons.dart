// Regenerar desde app/ con flutter test tool/render_inbly_icons.dart
import 'dart:io';
import 'dart:ui';

import 'package:inbly/shared/widgets/inbly_logo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Exportar el símbolo de Inbly para Android', () async {
    Future<void> render(
      String name,
      int size,
      double fraction, {
      bool dark = false,
      bool mask = false,
      bool tile = false,
    }) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final side = size.toDouble();
      if (tile) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, side, side),
            Radius.circular(side * .24),
          ),
          Paint()..color = const Color(0xFFF2FAF6),
        );
      }
      final offset = side * (1 - fraction) / 2;
      canvas.translate(offset, offset);
      InblyPainter(
        symbolOnly: true,
        reversed: dark,
        monochrome: mask,
      ).paint(canvas, Size.square(side * fraction));
      final picture = recorder.endRecording();
      final image = await picture.toImage(size, size);
      final data = await image.toByteData(format: ImageByteFormat.png);
      final file = File('android/app/src/main/res/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }

    for (final entry in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await render(
        'mipmap-${entry.key}/ic_launcher',
        entry.value,
        .69,
        tile: true,
      );
    }
    await render('drawable-xxxhdpi/inbly_foreground', 432, .51);
    await render('drawable-xxxhdpi/inbly_mono', 432, .51, mask: true);
    for (final dark in [false, true]) {
      final folder = dark ? 'drawable-night-xxxhdpi' : 'drawable-xxxhdpi';
      await render('$folder/inbly_launch', 1152, 96 / 288, dark: true);
    }
  });
}
