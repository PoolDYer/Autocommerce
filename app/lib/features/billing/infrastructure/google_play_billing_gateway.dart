import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/plan_quota_policy.dart';
import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/billing_models.dart';

/// Adaptador real de suscripciones con Google Play Billing + verificación server-side (`billing-verify`).
final class GooglePlayBillingGateway implements BillingGateway {
  const GooglePlayBillingGateway({this.productId = 'pro_subscription'});

  final String productId;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  BillingSnapshot loadCurrentSnapshot() => const BillingSnapshot(
    activeTier: PlanTier.free,
    usedMonthlyAutoReplies: 0,
    usedMonthlyOrders: 0,
    resetDateLabel: '1 de cada mes (America/Lima)',
    isSimulated: false,
    subscriptionStateLabel: 'Gratis',
  );

  @override
  List<PlanQuotaPolicy> listAvailablePlans() => [
    PlanQuotaPolicy.forTier(PlanTier.free),
    PlanQuotaPolicy.forTier(PlanTier.proMonthly),
    PlanQuotaPolicy.forTier(PlanTier.proAnnual),
  ];

  @override
  Future<Result<BillingSnapshot>> fetchCurrentSnapshot(
    String businessId,
  ) async {
    if (businessId.isEmpty) return Success(loadCurrentSnapshot());
    try {
      final now = DateTime.now();
      final periodKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      final sub = await _client
          .from('subscriptions')
          .select('base_plan_id, state, expires_at')
          .eq('business_id', businessId)
          .maybeSingle();

      final usageRows = await _client
          .from('usage_counters')
          .select('metric, used')
          .eq('business_id', businessId)
          .eq('period_key', periodKey);

      var autoReplies = 0;
      var orders = 0;
      for (final row in usageRows) {
        if (row['metric'] == 'auto_replies') {
          autoReplies = (row['used'] as num?)?.toInt() ?? 0;
        } else if (row['metric'] == 'orders') {
          orders = (row['used'] as num?)?.toInt() ?? 0;
        }
      }

      final state = (sub?['state'] as String?) ?? 'free';
      final basePlan = (sub?['base_plan_id'] as String?) ?? 'free';
      final isEntitled =
          state == 'active' ||
          state == 'grace_period' ||
          state == 'canceled_pending_expiry';

      final tier = !isEntitled
          ? PlanTier.free
          : (basePlan == 'annual' ? PlanTier.proAnnual : PlanTier.proMonthly);

      final stateLabel = switch (state) {
        'active' => 'Activa',
        'grace_period' => 'Período de gracia',
        'on_hold' => 'En espera de pago',
        'canceled_pending_expiry' => 'Cancelada (vigente hasta vencimiento)',
        'expired' => 'Vencida',
        'revoked' => 'Revocada',
        _ => 'Gratis',
      };

      final expiresRaw = sub?['expires_at'] as String?;
      final expiresDt = DateTime.tryParse(expiresRaw ?? '')?.toLocal();
      final expiresLabel = expiresDt == null
          ? null
          : '${expiresDt.day.toString().padLeft(2, '0')}/${expiresDt.month.toString().padLeft(2, '0')}/${expiresDt.year}';

      return Success(
        BillingSnapshot(
          activeTier: tier,
          usedMonthlyAutoReplies: autoReplies,
          usedMonthlyOrders: orders,
          resetDateLabel: '1 de cada mes (America/Lima)',
          isSimulated: false,
          subscriptionStateLabel: stateLabel,
          expiresAtLabel: expiresLabel,
        ),
      );
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo consultar tu suscripción actual.'),
      );
    }
  }

  @override
  Future<Result<BillingSnapshot>> purchasePlan({
    required String businessId,
    required PlanTier tier,
  }) async {
    if (tier == PlanTier.free) {
      return const Failure(
        ValidationAppError(
          'Para cancelar o cambiar a Gratis, gestiona tu suscripción desde Google Play.',
        ),
      );
    }

    try {
      final iap = InAppPurchase.instance;
      final available = await iap.isAvailable();
      if (!available) {
        return const Failure(
          NetworkAppError(
            'Google Play Billing no está disponible en este dispositivo.',
          ),
        );
      }

      final response = await iap.queryProductDetails({productId});
      if (response.productDetails.isEmpty) {
        return const Failure(
          ValidationAppError(
            'El producto de suscripción aún no está activo en Google Play Console.',
          ),
        );
      }

      final details = response.productDetails.first;
      final completer = Completer<Result<BillingSnapshot>>();
      late StreamSubscription<List<PurchaseDetails>> sub;

      sub = iap.purchaseStream.listen((purchases) async {
        for (final purchase in purchases) {
          if (purchase.productID != productId) continue;
          if (purchase.status == PurchaseStatus.error ||
              purchase.status == PurchaseStatus.canceled) {
            await sub.cancel();
            if (!completer.isCompleted) {
              completer.complete(
                Failure(
                  ValidationAppError(
                    purchase.status == PurchaseStatus.canceled
                        ? 'Compra cancelada.'
                        : 'Google Play reportó un error en la compra.',
                  ),
                ),
              );
            }
            return;
          }
          if (purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored) {
            final verifyResp = await _client.functions.invoke(
              'billing-verify',
              body: {
                'business_id': businessId,
                'product_id': purchase.productID,
                'base_plan_id': tier == PlanTier.proAnnual
                    ? 'annual'
                    : 'monthly',
                'purchase_token':
                    purchase.verificationData.serverVerificationData,
              },
            );
            if (purchase.pendingCompletePurchase) {
              await iap.completePurchase(purchase);
            }
            await sub.cancel();
            if (verifyResp.status >= 400) {
              if (!completer.isCompleted) {
                completer.complete(
                  const Failure(
                    ValidationAppError(
                      'No se pudo verificar la suscripción con Google Play en el servidor.',
                    ),
                  ),
                );
              }
            } else {
              final refreshed = await fetchCurrentSnapshot(businessId);
              if (!completer.isCompleted) completer.complete(refreshed);
            }
            return;
          }
        }
      });

      final started = await iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      );
      if (!started) {
        await sub.cancel();
        return const Failure(
          ValidationAppError('No se pudo iniciar el flujo de Google Play.'),
        );
      }

      return await completer.future.timeout(
        const Duration(seconds: 90),
        onTimeout: () async {
          await sub.cancel();
          return const Failure(
            NetworkAppError(
              'La confirmación de Google Play sigue pendiente. Usa "Restaurar compras" en unos segundos.',
            ),
          );
        },
      );
    } on Exception {
      return const Failure(
        NetworkAppError('Error al conectar con Google Play Billing.'),
      );
    }
  }

  @override
  Future<Result<BillingSnapshot>> restorePurchases(String businessId) async {
    try {
      final iap = InAppPurchase.instance;
      if (await iap.isAvailable()) {
        await iap.restorePurchases();
      }
      return await fetchCurrentSnapshot(businessId);
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudieron restaurar las compras.'),
      );
    }
  }
}
