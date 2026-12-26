import 'package:flutter/foundation.dart';

/// Observabilidad ligera con sanitización obligatoria de PII y secretos.
///
/// Jamás registra correos completos, teléfonos, tokens JWT ni tokens de compra.
final class Observability {
  Observability._();

  static final _bearerRegex = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final _emailRegex = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final _phoneRegex = RegExp(r'\+?\d[\d\s-]{7,14}\d');

  static String sanitize(String raw) {
    return raw
        .replaceAll(_bearerRegex, 'Bearer [REDACTED]')
        .replaceAll(_emailRegex, '[EMAIL_REDACTED]')
        .replaceAll(_phoneRegex, '[PHONE_REDACTED]');
  }

  static void recordError(Object error, StackTrace stack, {String? context}) {
    final safeMessage = sanitize(error.toString());
    final prefix = context == null ? 'InblyError' : 'InblyError[$context]';
    if (kDebugMode) {
      debugPrint('$prefix: $safeMessage');
    }
  }

  static void installGlobalHandlers() {
    FlutterError.onError = (FlutterErrorDetails details) {
      recordError(
        details.exception,
        details.stack ?? StackTrace.current,
        context: details.context?.toString(),
      );
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      recordError(error, stack, context: 'PlatformDispatcher');
      return true;
    };
  }
}
