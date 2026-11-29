import 'package:equatable/equatable.dart';

import '../config/subscription_plans.dart';

/// Ödeme işlemi sonucu durumu.
enum PaymentStatus {
  success,
  cancelled,
  failed,
}

/// Ödeme servisinden dönen standart sonuç modeli.
class PaymentResult extends Equatable {
  const PaymentResult({
    required this.status,
    required this.planId,
    this.transactionId,
    this.paidAt,
    this.expiresAt,
    this.message,
  });

  final PaymentStatus status;
  final String planId;
  final String? transactionId;
  final DateTime? paidAt;
  final DateTime? expiresAt;
  final String? message;

  bool get isSuccess => status == PaymentStatus.success;

  @override
  List<Object?> get props => [
        status,
        planId,
        transactionId,
        paidAt,
        expiresAt,
        message,
      ];
}

/// İş veren abonelik ödeme servisi soyut arayüzü.
///
/// v1 (MVP): [MockPaymentService] ile gerçek ödeme olmadan çalışır.
/// v2 (Yayın): Google Play Billing / Apple In-App Purchase bu arayüzü uygular;
/// iş mantığı ve UI katmanı değişmeden gerçek ödemeye geçilir.
abstract interface class PaymentService {
  /// Kullanılabilir abonelik planlarını döndürür.
  Future<List<SubscriptionPlan>> getAvailablePlans();

  /// Seçilen abonelik planını satın alır.
  Future<PaymentResult> purchaseSubscription({
    required SubscriptionPlan plan,
    required String userId,
  });

  /// Mevcut abonelikleri geri yükler (mağaza entegrasyonu için hazır arayüz).
  Future<PaymentResult?> restorePurchases({
    required String userId,
  });
}
