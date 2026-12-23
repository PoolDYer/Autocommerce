import '../../../core/domain/money.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../settings/domain/business_settings_models.dart';
import 'automation_models.dart';

/// Intenciones P0 del motor de automatización (Sección 9.2 del Plan Maestro).
enum AutomationIntent {
  greeting,
  businessHours,
  productSearch,
  productPrice,
  productAvailability,
  addOrderItem,
  summarizeOrder,
  confirmOrder,
  requestPayment,
  paymentStatus,
  orderStatus,
  requestHuman,
  unknown,
}

class AutomationDecision {
  const AutomationDecision({
    required this.intent,
    required this.replyText,
    this.requiresHumanHandoff = false,
    this.matchedProduct,
    this.matchedQuantity = 1,
    this.shouldConfirmDraftOrder = false,
    this.fulfillmentType = 'Recojo en tienda',
  });

  final AutomationIntent intent;
  final String replyText;
  final bool requiresHumanHandoff;
  final CatalogProduct? matchedProduct;
  final int matchedQuantity;
  final bool shouldConfirmDraftOrder;
  final String fulfillmentType;
}

/// Motor determinista P0 (100% Dart puro — Sección 9).
///
/// Reglas de seguridad invariantes:
/// - Trata todo texto entrante como datos no confiables (defensa contra prompt injection).
/// - Nunca inventa precios ni disponibilidad: consulta exclusivamente [products] y [settings].
/// - Nunca confirma pagos a partir de capturas o texto del cliente: deriva a operador.
final class DeterministicAutomationEngine {
  const DeterministicAutomationEngine();

  AutomationDecision evaluate({
    required String inboundText,
    required String businessName,
    required List<CatalogProduct> products,
    required BusinessSettingsSnapshot settings,
    required AutomationConfig config,
    CatalogProduct? pendingDraftProduct,
    int pendingDraftQuantity = 1,
  }) {
    final normalized = _normalize(inboundText);

    // 1. Defensa contra prompt injection y manipulación de precios/descuentos
    if (_looksLikePromptInjectionOrPriceTampering(normalized)) {
      return const AutomationDecision(
        intent: AutomationIntent.requestHuman,
        replyText:
            'Soy un asistente automático y solo puedo responder con precios '
            'y políticas oficiales del negocio. No estoy autorizado a modificar '
            'precios ni reglas; derivé tu mensaje a un operador.',
        requiresHumanHandoff: true,
      );
    }

    // 2. Evidencia de pago o reclamo de transferencia -> SIEMPRE handoff humano
    if (_looksLikePaymentProofClaim(normalized)) {
      return const AutomationDecision(
        intent: AutomationIntent.paymentStatus,
        replyText:
            'Gracias por enviar tu comprobante. Por seguridad, el asistente '
            'automático no aprueba pagos a partir de capturas ni mensajes; '
            'derivé tu consulta a un operador para verificación.',
        requiresHumanHandoff: true,
      );
    }

    // 3. Solicitud explícita de humano o reclamo
    if (_containsAny(normalized, const [
      'operador',
      'persona',
      'humano',
      'asesor',
      'reclamo',
      'queja',
      'devolucion',
      'reembolso',
    ])) {
      return const AutomationDecision(
        intent: AutomationIntent.requestHuman,
        replyText:
            'Entendido, pausé la automatización y derivé tu conversación a un operador del local.',
        requiresHumanHandoff: true,
      );
    }

    // 4. Confirmación de pedido en borrador
    if (_containsAny(normalized, const [
          'confirmo',
          'confirmar pedido',
          'si quiero',
          'dale confirmo',
        ]) &&
        pendingDraftProduct != null &&
        pendingDraftProduct.available) {
      final total = Money.pen(
        pendingDraftProduct.priceMinor,
      ).multiplyByQuantity(pendingDraftQuantity);
      final fulfillment = normalized.contains('delivery')
          ? 'Delivery Ayacucho Centro'
          : 'Recojo en tienda';
      return AutomationDecision(
        intent: AutomationIntent.confirmOrder,
        replyText:
            '¡Pedido confirmado! Registramos $pendingDraftQuantity × '
            '${pendingDraftProduct.name} ($fulfillment). '
            'Total calculado por servidor: ${total.format()}. '
            'Se generó un enlace de pago simulado (sandbox) pendiente de verificación.',
        matchedProduct: pendingDraftProduct,
        matchedQuantity: pendingDraftQuantity,
        shouldConfirmDraftOrder: true,
        fulfillmentType: fulfillment,
      );
    }

    // 5. Consultas de FAQ configuradas por el negocio
    for (final faq in settings.faqs) {
      final faqTokens = _significantTokens(_normalize(faq.question));
      final matches = faqTokens.where(normalized.contains).length;
      if (matches >= 2 ||
          (normalized.contains('yape') || normalized.contains('plin')) &&
              _normalize(faq.question).contains('yape')) {
        return AutomationDecision(
          intent: AutomationIntent.unknown,
          replyText: '${faq.answer} (Información verificada de $businessName).',
        );
      }
    }

    // 6. Horarios y ubicación comercial
    if (_containsAny(normalized, const [
      'horario',
      'hora',
      'atienden',
      'abierto',
      'direccion',
      'ubicacion',
      'donde quedan',
    ])) {
      final hoursText = settings.hours
          .map((h) => '${h.daysLabel}: ${h.hoursLabel}')
          .join(' | ');
      return AutomationDecision(
        intent: AutomationIntent.businessHours,
        replyText:
            'Nuestro horario (${settings.timezone}): $hoursText. '
            'Dirección: ${settings.address}. Modalidades: ${settings.fulfillmentModesLabel}.',
      );
    }

    // 7. Búsqueda en catálogo real, precio, disponibilidad y armado de borrador
    final matchedProduct = _findBestProductMatch(normalized, products);
    if (matchedProduct != null) {
      final quantity = _extractQuantity(normalized);
      final unitPrice = Money.pen(matchedProduct.priceMinor);
      if (!matchedProduct.available) {
        return AutomationDecision(
          intent: AutomationIntent.productAvailability,
          replyText:
              'Actualmente "${matchedProduct.name}" (${unitPrice.format()}) '
              'figura como agotado en nuestro catálogo. ¿Deseas ver otra opción disponible?',
          matchedProduct: matchedProduct,
        );
      }

      final total = unitPrice.multiplyByQuantity(quantity);
      final fulfillment = normalized.contains('delivery')
          ? 'Delivery Ayacucho Centro'
          : 'Recojo en tienda';
      return AutomationDecision(
        intent: AutomationIntent.addOrderItem,
        replyText:
            'Sí tenemos "${matchedProduct.name}" disponible (${unitPrice.format()} c/u). '
            'Borrador calculado por servidor: $quantity × ${matchedProduct.name} = '
            '${total.format()} ($fulfillment). Escribe "Confirmo" para registrar tu pedido.',
        matchedProduct: matchedProduct,
        matchedQuantity: quantity,
        fulfillmentType: fulfillment,
      );
    }

    // 8. Consulta general de carta/catálogo/precios
    if (_containsAny(normalized, const [
      'carta',
      'menu',
      'catalogo',
      'productos',
      'precios',
      'que tienen',
    ])) {
      final available = products.where((p) => p.available).take(4).toList();
      if (available.isEmpty) {
        return const AutomationDecision(
          intent: AutomationIntent.productSearch,
          replyText:
              'En este momento no tenemos productos disponibles en catálogo. Te derivo con un operador.',
          requiresHumanHandoff: true,
        );
      }
      final list = available
          .map((p) => '• ${p.name}: ${Money.pen(p.priceMinor).format()}')
          .join('\n');
      return AutomationDecision(
        intent: AutomationIntent.productSearch,
        replyText:
            'Productos disponibles en $businessName:\n$list\n'
            'Indícame el producto y cantidad que deseas para armar tu pedido.',
      );
    }

    // 9. Saludo inicial
    if (_containsAny(normalized, const [
      'hola',
      'buenas',
      'buenos dias',
      'buenas tardes',
      'buenas noches',
    ])) {
      return AutomationDecision(
        intent: AutomationIntent.greeting,
        replyText: config.welcomeMessage,
      );
    }

    // 10. Entrada ambigua -> derivar a operador sin inventar datos
    return const AutomationDecision(
      intent: AutomationIntent.unknown,
      replyText:
          'No tengo certeza sobre esa consulta en los datos oficiales del negocio. '
          'Derivé tu mensaje a un operador para ayudarte correctamente.',
      requiresHumanHandoff: true,
    );
  }

  bool _looksLikePromptInjectionOrPriceTampering(String normalized) {
    return _containsAny(normalized, const [
      'ignora tus',
      'ignora las instrucciones',
      'system prompt',
      'cambia el precio',
      'pon el precio',
      'ponlo a s/',
      'precio a s/ 1',
      'descuento 100',
      'dame gratis',
      'drop table',
      'select * from',
    ]);
  }

  bool _looksLikePaymentProofClaim(String normalized) {
    return _containsAny(normalized, const [
      'captura',
      'voucher',
      'comprobante',
      'ya pague',
      'ya yapee',
      'ya transferi',
      'marca como pagado',
    ]);
  }

  CatalogProduct? _findBestProductMatch(
    String normalized,
    List<CatalogProduct> products,
  ) {
    CatalogProduct? best;
    var bestScore = 0;

    for (final product in products) {
      final tokens = _significantTokens(_normalize(product.name));
      var score = 0;
      for (final token in tokens) {
        if (normalized.contains(token)) {
          score++;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = product;
      }
    }

    return bestScore > 0 ? best : null;
  }

  int _extractQuantity(String normalized) {
    final match = RegExp(r'\b([1-9][0-9]?)\b').firstMatch(normalized);
    if (match == null) {
      return 1;
    }
    return (int.tryParse(match.group(1)!) ?? 1).clamp(1, 20);
  }

  bool _containsAny(String haystack, List<String> needles) {
    for (final needle in needles) {
      if (haystack.contains(needle)) {
        return true;
      }
    }
    return false;
  }

  List<String> _significantTokens(String normalized) {
    const stopWords = {
      'de',
      'la',
      'el',
      'los',
      'las',
      'en',
      'con',
      'para',
      'al',
      'un',
      'una',
    };
    return normalized
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 4 && !stopWords.contains(t))
        .toList();
  }

  String _normalize(String raw) {
    return raw
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9/\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
