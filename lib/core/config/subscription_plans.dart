import 'package:equatable/equatable.dart';

/// İş veren abonelik planı modeli.
/// Tüm plan adları, fiyatlar ve haklar tek dosyada toplanır;
/// müşteri nihai fiyatları belirlediğinde sadece bu dosya güncellenir.
class SubscriptionPlan extends Equatable {
  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.tagline,
    required this.priceText,
    required this.priceTry,
    required this.durationDays,
    required this.monthlyJobLimit,
    required this.features,
    this.isRecommended = false,
  });

  final String id;
  final String name;
  final String tagline;
  final String priceText;
  final double priceTry;
  final int durationDays;
  final int monthlyJobLimit;
  final List<String> features;
  final bool isRecommended;

  @override
  List<Object?> get props => [
        id,
        name,
        tagline,
        priceText,
        priceTry,
        durationDays,
        monthlyJobLimit,
        features,
        isRecommended,
      ];
}

/// MVP dönemi sahte (mock) abonelik planları.
/// Gerçek mağaza ürün kimlikleri ve fiyatlar yayın aşamasında güncellenir.
abstract final class SubscriptionPlans {
  static const SubscriptionPlan starterMonthly = SubscriptionPlan(
    id: 'kik_employer_starter_monthly',
    name: 'Başlangıç',
    tagline: 'Küçük işletmeler için aylık ilan paketi',
    priceText: '₺499 / ay',
    priceTry: 499,
    durationDays: 30,
    monthlyJobLimit: 5,
    features: [
      'Aylık 5 normal veya günlük ilan yayınlama',
      'Kayıtlı iş arayanlar listesine erişim',
      'Başvuran CV görüntüleme ve geri bildirim',
    ],
  );

  static const SubscriptionPlan proMonthly = SubscriptionPlan(
    id: 'kik_employer_pro_monthly',
    name: 'Profesyonel',
    tagline: 'Aktif işe alım yapan işletmeler için',
    priceText: '₺899 / ay',
    priceTry: 899,
    durationDays: 30,
    monthlyJobLimit: 15,
    isRecommended: true,
    features: [
      'Aylık 15 normal veya günlük ilan yayınlama',
      'Kayıtlı iş arayanlar listesine sınırsız erişim',
      'Başvuran CV görüntüleme ve geri bildirim',
      'Öncelikli ilan yönetimi',
    ],
  );

  static const SubscriptionPlan businessQuarterly = SubscriptionPlan(
    id: 'kik_employer_business_quarterly',
    name: 'Kurumsal 3 Aylık',
    tagline: '3 aylık avantajlı iş veren paketi',
    priceText: '₺2.299 / 3 ay',
    priceTry: 2299,
    durationDays: 90,
    monthlyJobLimit: 30,
    features: [
      'Aylık 30 normal veya günlük ilan yayınlama',
      'Kayıtlı iş arayanlar listesine sınırsız erişim',
      'Başvuran CV görüntüleme ve geri bildirim',
      '3 ay boyunca kesintisiz kullanım',
    ],
  );

  static const List<SubscriptionPlan> all = [
    starterMonthly,
    proMonthly,
    businessQuarterly,
  ];

  static SubscriptionPlan? findById(String? id) {
    if (id == null) return null;
    for (final plan in all) {
      if (plan.id == id) return plan;
    }
    return null;
  }
}
