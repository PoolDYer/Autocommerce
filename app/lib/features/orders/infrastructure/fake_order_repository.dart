import '../../payments/domain/payment_models.dart';
import '../domain/order_models.dart';

/// Adaptador Fake en memoria para Fase 1 y pruebas automatizadas.
final class FakeOrderRepository implements OrderRepository {
  const FakeOrderRepository();

  @override
  List<OrderRecord> loadOrders() => const [
    OrderRecord(
      id: 'ord-01',
      code: 'PED-1042',
      customerName: 'Lucía Paredes (DEMO)',
      fulfillmentType: 'Recojo en tienda',
      state: OrderState.awaitingPayment,
      updatedAtLabel: 'Hoy · 18:42',
      items: [
        OrderItem(
          productId: 'prod-01',
          nameSnapshot: 'Hamburguesa Clásica Huamanga',
          unitPriceMinor: 1800,
          quantity: 2,
        ),
      ],
      payment: PaymentSummary(
        providerLabel: 'Culqi Sandbox (simulado)',
        reference: 'DEMO-PAY-1042',
        amountMinor: 3600,
        state: PaymentState.pending,
      ),
    ),
    OrderRecord(
      id: 'ord-02',
      code: 'PED-1041',
      customerName: 'Jorge Huamán (DEMO)',
      fulfillmentType: 'Delivery Ayacucho Centro',
      state: OrderState.confirmed,
      updatedAtLabel: 'Hoy · 18:16',
      items: [
        OrderItem(
          productId: 'prod-03',
          nameSnapshot: 'Lomo Saltado al Wok',
          unitPriceMinor: 2800,
          quantity: 1,
        ),
        OrderItem(
          productId: 'prod-05',
          nameSnapshot: 'Chicha Morada 1 Litro',
          unitPriceMinor: 1200,
          quantity: 1,
        ),
      ],
      payment: PaymentSummary(
        providerLabel: 'Evidencia manual (pendiente)',
        reference: 'MAN-1041',
        amountMinor: 4000,
        state: PaymentState.manualReview,
        reconciliationNote:
            'Captura recibida como evidencia; requiere verificación del operador.',
      ),
    ),
    OrderRecord(
      id: 'ord-03',
      code: 'PED-1040',
      customerName: 'Ana Torres (DEMO)',
      fulfillmentType: 'Recojo en tienda',
      state: OrderState.preparing,
      updatedAtLabel: 'Hoy · 17:50',
      items: [
        OrderItem(
          productId: 'prod-02',
          nameSnapshot: 'Hamburguesa Royal Doble',
          unitPriceMinor: 2450,
          quantity: 2,
        ),
      ],
      payment: PaymentSummary(
        providerLabel: 'Culqi Sandbox (simulado)',
        reference: 'DEMO-PAY-1040',
        amountMinor: 4900,
        state: PaymentState.verified,
      ),
    ),
  ];
}
