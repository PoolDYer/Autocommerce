import 'package:autocommerce/core/domain/money.dart';
import 'package:autocommerce/core/domain/plan_quota_policy.dart';
import 'package:autocommerce/core/domain/result.dart';
import 'package:autocommerce/core/domain/role_authorization_policy.dart';
import 'package:autocommerce/core/errors/app_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money Value Object', () {
    test(
      'supports exact integer arithmetic and rejects mismatched currency',
      () {
        const a = Money.pen(1800);
        const b = Money.pen(1250);

        expect((a + b).minorUnits, 3050);
        expect((a - b).minorUnits, 550);
        expect(a.multiplyByQuantity(2), const Money.pen(3600));
        expect((a + b).format(), 'S/ 30.50');

        const usd = Money(minorUnits: 500, currencyCode: 'USD');
        expect(() => a + usd, throwsArgumentError);
      },
    );
  });

  group('PlanQuotaPolicy & RoleAuthorizationPolicy', () {
    test('enforces Section 5 commercial limits per plan tier', () {
      final free = PlanQuotaPolicy.forTier(PlanTier.free);
      final proMonthly = PlanQuotaPolicy.forTier(PlanTier.proMonthly);
      final proAnnual = PlanQuotaPolicy.forTier(PlanTier.proAnnual);

      expect(free.maxActiveProducts, 20);
      expect(free.maxMonthlyAutoReplies, 50);
      expect(free.maxMonthlyOrders, 30);
      expect(free.canActivateAnotherProduct(19), isTrue);
      expect(free.canActivateAnotherProduct(20), isFalse);

      // Plan anual mantiene las mismas cuotas mensuales que Pro mensual (Sección 5).
      expect(proAnnual.maxActiveProducts, proMonthly.maxActiveProducts);
      expect(proAnnual.maxMonthlyAutoReplies, proMonthly.maxMonthlyAutoReplies);
      expect(proAnnual.maxMonthlyOrders, proMonthly.maxMonthlyOrders);
    });

    test('separates owner and operator permissions cleanly', () {
      expect(RoleAuthorizationPolicy.canManageBilling(UserRole.owner), isTrue);
      expect(
        RoleAuthorizationPolicy.canManageBilling(UserRole.operator),
        isFalse,
      );
      expect(
        RoleAuthorizationPolicy.canManageIntegrations(UserRole.operator),
        isFalse,
      );
      expect(
        RoleAuthorizationPolicy.canHandleConversations(UserRole.operator),
        isTrue,
      );
    });
  });

  group('Result<T> ADT', () {
    test('folds and maps success and failure cleanly', () {
      const Result<int> ok = Success(10);
      const Result<int> err = Failure(ValidationAppError('Dato inválido'));

      expect(ok.map((v) => v * 2).valueOrNull, 20);
      expect(err.isFailure, isTrue);
      expect(err.errorOrNull?.userMessage, 'Dato inválido');
    });
  });
}
