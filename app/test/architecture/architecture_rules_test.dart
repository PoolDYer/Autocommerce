import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pruebas automáticas de aptitud arquitectónica (Architecture Fitness Functions).
///
/// Garantizan en cada commit y CI que el Monolito Modular y Clean Architecture
/// jamás se degraden al incorporar Fases 2–10.
void main() {
  final libDir = Directory('lib');

  List<File> dartFilesUnder(String relativePath) {
    final dir = Directory('${libDir.path}/$relativePath');
    if (!dir.existsSync()) {
      return const [];
    }
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
  }

  List<String> extractImports(File file) {
    final importRegex = RegExp(r'''^\s*import\s+['"]([^'"]+)['"]''');
    return file
        .readAsLinesSync()
        .map((line) => importRegex.firstMatch(line)?.group(1))
        .whereType<String>()
        .toList();
  }

  String normalize(String path) => path.replaceAll('\\', '/');

  group('Modular Monolith & Clean Architecture fitness rules', () {
    test(
      'domain layer stays 100% pure Dart (no Flutter, Riverpod, infra or UI)',
      () {
        final domainFiles = [
          ...dartFilesUnder('core/domain'),
          ...dartFilesUnder(
            'features',
          ).where((f) => normalize(f.path).contains('/domain/')),
        ];

        expect(domainFiles, isNotEmpty);

        const forbiddenPatterns = [
          'package:flutter/',
          'package:flutter_riverpod/',
          'package:go_router/',
          '/application/',
          '/infrastructure/',
          '/data/',
          '/presentation/',
        ];

        final violations = <String>[];
        for (final file in domainFiles) {
          for (final imp in extractImports(file)) {
            for (final forbidden in forbiddenPatterns) {
              if (imp.contains(forbidden)) {
                violations.add('${normalize(file.path)} -> $imp');
              }
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'La capa domain/ no puede depender de frameworks, UI ni infraestructura.',
        );
      },
    );

    test(
      'application layer never imports infrastructure, data or presentation',
      () {
        final appFiles = dartFilesUnder(
          'features',
        ).where((f) => normalize(f.path).contains('/application/')).toList();

        expect(appFiles, isNotEmpty);

        const forbiddenPatterns = [
          '/infrastructure/',
          '/data/',
          '/presentation/',
        ];
        final violations = <String>[];

        for (final file in appFiles) {
          for (final imp in extractImports(file)) {
            for (final forbidden in forbiddenPatterns) {
              if (imp.contains(forbidden)) {
                violations.add('${normalize(file.path)} -> $imp');
              }
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'La capa application/ debe depender solo de puertos de domain/ y del Composition Root.',
        );
      },
    );

    test('presentation and routing never import infrastructure or data', () {
      final uiFiles = [
        ...dartFilesUnder('core/routing'),
        ...dartFilesUnder(
          'features',
        ).where((f) => normalize(f.path).contains('/presentation/')),
      ];

      expect(uiFiles, isNotEmpty);

      final violations = <String>[];
      for (final file in uiFiles) {
        for (final imp in extractImports(file)) {
          if (imp.contains('/infrastructure/') || imp.contains('/data/')) {
            violations.add('${normalize(file.path)} -> $imp');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Presentation y Routing jamás deben importar implementaciones concretas de infraestructura.',
      );
    });

    test('infrastructure layer never imports application or presentation', () {
      final infraFiles = dartFilesUnder(
        'features',
      ).where((f) => normalize(f.path).contains('/infrastructure/')).toList();

      expect(infraFiles, isNotEmpty);

      final violations = <String>[];
      for (final file in infraFiles) {
        for (final imp in extractImports(file)) {
          if (imp.contains('/application/') || imp.contains('/presentation/')) {
            violations.add('${normalize(file.path)} -> $imp');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Infrastructure solo debe implementar contratos de domain/ sin acoplarse a application/ ni presentation/.',
      );
    });

    test('only Composition Root (app/di/) imports feature infrastructure', () {
      final allLibFiles = dartFilesUnder('');
      final violations = <String>[];

      for (final file in allLibFiles) {
        final normalizedPath = normalize(file.path);
        if (normalizedPath.endsWith('app/di/app_module_providers.dart')) {
          continue;
        }
        for (final imp in extractImports(file)) {
          if (imp.contains('/infrastructure/')) {
            violations.add('$normalizedPath -> $imp');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Solo el Composition Root (lib/app/di/app_module_providers.dart) puede cablear adaptadores concretos.',
      );
    });
  });
}
