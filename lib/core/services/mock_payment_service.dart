import '../config/subscription_plans.dart';
import 'payment_service.dart';

/// MVP dönemi sahte (mock) abonelik ödeme servisi.
///
/// Gerçek ücret tahsil etmez; kısa bir bekleme sonrası başarılı [PaymentResult]
/// döndürür.
///
/// TODO(v2-payment): Yayın sürümünde Google Play Billing & Apple IAP
/// implementasyonu ile değiştirilip sunucu tarafı doğrulama eklenecek.
class MockPaymentService implements PaymentService {
  const MockPaymentService({
    this.simulatedDelay = const Duration(milliseconds: 600),
  });

  final Duration simulatedDelay;

  @override
  Future<List<SubscriptionPlan>> getAvailablePlans() async {
    return SubscriptionPlans.all;
  }

  @override
  Future<PaymentResult> purchaseSubscription({
    required SubscriptionPlan plan,
    required String userId,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final now = DateTime.now();
    final expiresAt = now.add(Duration(days: plan.durationDays));

    return PaymentResult(
      status: PaymentStatus.success,
      planId: plan.id,
      transactionId: 'mock_${userId}_${now.millisecondsSinceEpoch}',
      paidAt: now,
      expiresAt: expiresAt,
      message: 'Mock abonelik başarıyla aktifleştirildi.',
    );
  }

  @override
  Future<PaymentResult?> restorePurchases({
    required String userId,
  }) async {
    return null;
  }
}
