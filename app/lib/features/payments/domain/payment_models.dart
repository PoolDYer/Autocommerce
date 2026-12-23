/// Estados de intento de pago independientes del estado del pedido (Sección 11.4).
enum PaymentState {
  pending,
  verified,
  expired,
  failed,
  refunded,
  manualReview,
  reconciledManually;

  String get displayLabel => switch (this) {
    PaymentState.pending => 'Pago pendiente',
    PaymentState.verified => 'Verificado por proveedor',
    PaymentState.expired => 'Enlace/QR expirado',
    PaymentState.failed => 'Pago fallido',
    PaymentState.refunded => 'Reembolsado',
    PaymentState.manualReview => 'En revisión manual',
    PaymentState.reconciledManually => 'Conciliado manualmente',
  };

  List<PaymentState> get allowedNextStates => switch (this) {
    PaymentState.pending => const [
      PaymentState.verified,
      PaymentState.expired,
      PaymentState.failed,
      PaymentState.manualReview,
      PaymentState.reconciledManually,
    ],
    PaymentState.manualReview => const [
      PaymentState.verified,
      PaymentState.reconciledManually,
      PaymentState.failed,
    ],
    PaymentState.verified => const [PaymentState.refunded],
    PaymentState.reconciledManually => const [PaymentState.refunded],
    PaymentState.expired => const [],
    PaymentState.failed => const [],
    PaymentState.refunded => const [],
  };
}

class PaymentSummary {
  const PaymentSummary({
    required this.providerLabel,
    required this.reference,
    required this.amountMinor,
    required this.state,
    this.reconciliationNote,
  });

  final String providerLabel;
  final String reference;
  final int amountMinor;
  final PaymentState state;
  final String? reconciliationNote;

  PaymentSummary copyWith({PaymentState? state, String? reconciliationNote}) {
    return PaymentSummary(
      providerLabel: providerLabel,
      reference: reference,
      amountMinor: amountMinor,
      state: state ?? this.state,
      reconciliationNote: reconciliationNote ?? this.reconciliationNote,
    );
  }
}
