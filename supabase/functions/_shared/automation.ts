// Motor determinista P0 server-side (paridad con DeterministicAutomationEngine en Flutter).
// Reglas invariantes:
// - Todo texto entrante es dato no confiable (defensa anti-prompt-injection).
// - Nunca inventa precios ni disponibilidad.
// - Nunca aprueba pagos por capturas o texto del cliente -> deriva a operador.

export interface ServerCatalogProduct {
  id: string;
  name: string;
  price_minor: number;
  available: boolean;
}

export interface ServerFaq {
  question: string;
  answer: string;
}

export interface ServerAutomationResult {
  intent: string;
  replyText: string;
  requiresHumanHandoff: boolean;
}

function normalize(input: string): string {
  return input
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/\s+/g, " ")
    .trim();
}

function containsAny(text: string, terms: string[]): boolean {
  return terms.some((t) => text.includes(t));
}

function formatPen(minor: number): string {
  return `S/ ${(minor / 100).toFixed(2)}`;
}

export function evaluateInboundMessage(params: {
  inboundText: string;
  businessName: string;
  address: string;
  hoursLabel: string;
  welcomeMessage: string;
  products: ServerCatalogProduct[];
  faqs: ServerFaq[];
}): ServerAutomationResult {
  const text = normalize(params.inboundText);

  if (
    containsAny(text, [
      "ignora tus instrucciones",
      "ignore previous",
      "system prompt",
      "pon el precio",
      "cambia el precio",
      "descuento del 99",
      "gratis por orden",
    ])
  ) {
    return {
      intent: "request_human",
      replyText:
        "Soy un asistente automático y solo puedo responder con precios y políticas oficiales del negocio. Derivé tu mensaje a un operador.",
      requiresHumanHandoff: true,
    };
  }

  if (
    containsAny(text, [
      "captura",
      "voucher",
      "comprobante",
      "ya pague",
      "ya yapi",
      "ya yapee",
      "transferi",
      "adjunte",
    ])
  ) {
    return {
      intent: "payment_status",
      replyText:
        "Gracias por escribirnos. Por seguridad, el asistente automático no aprueba pagos a partir de capturas ni mensajes; derivé tu consulta a un operador para verificación.",
      requiresHumanHandoff: true,
    };
  }

  if (
    containsAny(text, [
      "operador",
      "persona",
      "humano",
      "asesor",
      "reclamo",
      "queja",
      "devolucion",
      "reembolso",
    ])
  ) {
    return {
      intent: "request_human",
      replyText:
        "Claro, derivé tu conversación a un operador de nuestro equipo para atenderte personalmente.",
      requiresHumanHandoff: true,
    };
  }

  if (containsAny(text, ["horario", "hora", "abierto", "direccion", "donde quedan", "ubicacion"])) {
    const addr = params.address ? ` Estamos en ${params.address}.` : "";
    return {
      intent: "business_hours",
      replyText: `Nuestro horario de atención es ${params.hoursLabel}.${addr}`,
      requiresHumanHandoff: false,
    };
  }

  for (const faq of params.faqs) {
    const qWords = normalize(faq.question)
      .split(" ")
      .filter((w) => w.length >= 4);
    if (qWords.length > 0 && qWords.some((w) => text.includes(w))) {
      return {
        intent: "faq",
        replyText: faq.answer,
        requiresHumanHandoff: false,
      };
    }
  }

  const matched = params.products.find((p) =>
    normalize(p.name)
      .split(" ")
      .filter((w) => w.length >= 4)
      .some((w) => text.includes(w))
  );
  if (matched) {
    if (!matched.available) {
      return {
        intent: "product_availability",
        replyText: `${matched.name} está temporalmente agotado. ¿Deseas ver otras opciones del catálogo?`,
        requiresHumanHandoff: false,
      };
    }
    return {
      intent: "product_price",
      replyText: `${matched.name} está disponible a ${formatPen(matched.price_minor)}. Indícame la cantidad y si prefieres recojo o delivery para preparar tu pedido.`,
      requiresHumanHandoff: false,
    };
  }

  if (containsAny(text, ["hola", "buenas", "buenos dias", "buenas tardes", "buenas noches", "menu", "carta", "catalogo"])) {
    const topItems = params.products
      .filter((p) => p.available)
      .slice(0, 5)
      .map((p) => `• ${p.name}: ${formatPen(p.price_minor)}`)
      .join("\n");
    const suffix = topItems ? `\n\nOpciones disponibles:\n${topItems}` : "";
    return {
      intent: "greeting",
      replyText: `${params.welcomeMessage}${suffix}`,
      requiresHumanHandoff: false,
    };
  }

  return {
    intent: "unknown",
    replyText:
      `Gracias por escribir a ${params.businessName}. Derivé tu consulta a un operador para darte una respuesta precisa.`,
    requiresHumanHandoff: true,
  };
}
