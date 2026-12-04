import 'package:equatable/equatable.dart';

/// Alt kategori (fallback) veri modeli.
/// ID biçimi her zaman `{meslekId}.{altId}` şeklindedir.
class FallbackSubProfession extends Equatable {
  const FallbackSubProfession({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  Map<String, dynamic> toMap() => {'id': id, 'name': name};

  @override
  List<Object?> get props => [id, name];
}

/// Meslek (fallback) veri modeli.
class FallbackProfession extends Equatable {
  const FallbackProfession({
    required this.id,
    required this.name,
    this.requiresSkills = false,
    required this.subs,
  });

  final String id;
  final String name;
  final bool requiresSkills;
  final List<FallbackSubProfession> subs;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'requiresSkills': requiresSkills,
        'subs': subs.map((s) => s.toMap()).toList(),
      };

  @override
  List<Object?> get props => [id, name, requiresSkills, subs];
}

/// İlk açılışta veya çevrimdışı durumda kullanılacak gömülü yedek meslek listesi.
///
/// ÖNEMLİ: Bu liste `firebase/seed/professions.json` ve Firestore `config/professions`
/// dokümanı ile birebir uyumlu tutulmalıdır.
abstract final class FallbackProfessions {
  static const int version = 2;

  static const List<FallbackProfession> items = [
    FallbackProfession(
      id: 'yazilim_gelistirici',
      name: 'Yazılım Geliştirici',
      requiresSkills: true,
      subs: [
        FallbackSubProfession(
          id: 'yazilim_gelistirici.mobil',
          name: 'Mobil Uygulama Geliştirici',
        ),
        FallbackSubProfession(
          id: 'yazilim_gelistirici.web',
          name: 'Web Geliştirici',
        ),
        FallbackSubProfession(
          id: 'yazilim_gelistirici.backend',
          name: 'Backend Geliştirici',
        ),
        FallbackSubProfession(
          id: 'yazilim_gelistirici.ui_ux',
          name: 'UI / UX Tasarımcı',
        ),
        FallbackSubProfession(
          id: 'yazilim_gelistirici.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'su_tesisatcisi',
      name: 'Su Tesisatçısı',
      subs: [
        FallbackSubProfession(
          id: 'su_tesisatcisi.sihhi_tesisat',
          name: 'Sıhhi Tesisat',
        ),
        FallbackSubProfession(
          id: 'su_tesisatcisi.dogalgaz_kombi',
          name: 'Doğalgaz ve Kombi',
        ),
        FallbackSubProfession(
          id: 'su_tesisatcisi.kacak_tespit',
          name: 'Su Kaçağı Tespiti',
        ),
        FallbackSubProfession(
          id: 'su_tesisatcisi.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'boyaci',
      name: 'Boyacı ve Badana',
      subs: [
        FallbackSubProfession(
          id: 'boyaci.ic_cephe',
          name: 'İç Cephe Boya',
        ),
        FallbackSubProfession(
          id: 'boyaci.dis_cephe',
          name: 'Dış Cephe Boya',
        ),
        FallbackSubProfession(
          id: 'boyaci.alci_siva',
          name: 'Alçı ve Sıva',
        ),
        FallbackSubProfession(
          id: 'boyaci.duvar_kagidi',
          name: 'Duvar Kağıdı',
        ),
        FallbackSubProfession(
          id: 'boyaci.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'elektrikci',
      name: 'Elektrikçi',
      subs: [
        FallbackSubProfession(
          id: 'elektrikci.ev_tesisat',
          name: 'Ev ve Bina Tesisatı',
        ),
        FallbackSubProfession(
          id: 'elektrikci.ariza_bakim',
          name: 'Arıza ve Bakım',
        ),
        FallbackSubProfession(
          id: 'elektrikci.aydinlatma',
          name: 'Aydınlatma ve Pano',
        ),
        FallbackSubProfession(
          id: 'elektrikci.guvenlik_kamera',
          name: 'Güvenlik ve Kamera Sistemleri',
        ),
        FallbackSubProfession(
          id: 'elektrikci.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'kurye_lojistik',
      name: 'Kurye ve Lojistik',
      subs: [
        FallbackSubProfession(
          id: 'kurye_lojistik.moto_kurye',
          name: 'Moto Kurye',
        ),
        FallbackSubProfession(
          id: 'kurye_lojistik.aracli_kurye',
          name: 'Araçlı Kurye',
        ),
        FallbackSubProfession(
          id: 'kurye_lojistik.depo_gorevlisi',
          name: 'Depo Görevlisi',
        ),
        FallbackSubProfession(
          id: 'kurye_lojistik.sofor',
          name: 'Şoför / Dağıtım',
        ),
        FallbackSubProfession(
          id: 'kurye_lojistik.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'yeme_icme_servis',
      name: 'Yeme İçme ve Servis',
      subs: [
        FallbackSubProfession(
          id: 'yeme_icme_servis.garson',
          name: 'Garson / Komi',
        ),
        FallbackSubProfession(
          id: 'yeme_icme_servis.barista',
          name: 'Barista',
        ),
        FallbackSubProfession(
          id: 'yeme_icme_servis.asci',
          name: 'Aşçı / Mutfak Yardımcısı',
        ),
        FallbackSubProfession(
          id: 'yeme_icme_servis.bulasikci',
          name: 'Bulaşıkçı',
        ),
        FallbackSubProfession(
          id: 'yeme_icme_servis.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'satis_perakende',
      name: 'Satış ve Perakende',
      subs: [
        FallbackSubProfession(
          id: 'satis_perakende.magaza_satis',
          name: 'Mağaza Satış Danışmanı',
        ),
        FallbackSubProfession(
          id: 'satis_perakende.kasiyer',
          name: 'Kasiyer',
        ),
        FallbackSubProfession(
          id: 'satis_perakende.saha_satis',
          name: 'Saha Satış Temsilcisi',
        ),
        FallbackSubProfession(
          id: 'satis_perakende.reyon_gorevlisi',
          name: 'Reyon Görevlisi',
        ),
        FallbackSubProfession(
          id: 'satis_perakende.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'temizlik_bakim',
      name: 'Temizlik ve Bakım',
      subs: [
        FallbackSubProfession(
          id: 'temizlik_bakim.ev_temizligi',
          name: 'Ev Temizliği',
        ),
        FallbackSubProfession(
          id: 'temizlik_bakim.ofis_temizligi',
          name: 'Ofis ve İş Yeri Temizliği',
        ),
        FallbackSubProfession(
          id: 'temizlik_bakim.insaat_sonrasi',
          name: 'İnşaat Sonrası Temizlik',
        ),
        FallbackSubProfession(
          id: 'temizlik_bakim.bahce_bakim',
          name: 'Bahçe ve Çevre Bakımı',
        ),
        FallbackSubProfession(
          id: 'temizlik_bakim.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'insaat_tadilat',
      name: 'İnşaat ve Tadilat',
      subs: [
        FallbackSubProfession(
          id: 'insaat_tadilat.seramik_fayans',
          name: 'Seramik ve Fayans Ustası',
        ),
        FallbackSubProfession(
          id: 'insaat_tadilat.marangoz_mobilya',
          name: 'Marangoz ve Mobilya Montaj',
        ),
        FallbackSubProfession(
          id: 'insaat_tadilat.alcipan_tavan',
          name: 'Alçıpan ve Asma Tavan',
        ),
        FallbackSubProfession(
          id: 'insaat_tadilat.kaynak_demir',
          name: 'Kaynak ve Demir Doğrama',
        ),
        FallbackSubProfession(
          id: 'insaat_tadilat.diger',
          name: 'Diğer',
        ),
      ],
    ),
    FallbackProfession(
      id: 'ofis_idari',
      name: 'Ofis ve İdari İşler',
      requiresSkills: true,
      subs: [
        FallbackSubProfession(
          id: 'ofis_idari.on_muhasebe',
          name: 'Ön Muhasebe',
        ),
        FallbackSubProfession(
          id: 'ofis_idari.sekreter_resepsiyon',
          name: 'Sekreter ve Resepsiyon',
        ),
        FallbackSubProfession(
          id: 'ofis_idari.musteri_hizmetleri',
          name: 'Müşteri Hizmetleri / Çağrı Merkezi',
        ),
        FallbackSubProfession(
          id: 'ofis_idari.veri_girisi',
          name: 'Veri Girişi ve Operasyon',
        ),
        FallbackSubProfession(
          id: 'ofis_idari.diger',
          name: 'Diğer',
        ),
      ],
    ),
  ];

  static Map<String, dynamic> toDocumentMap() => {
        'version': version,
        'items': items.map((item) => item.toMap()).toList(),
      };
}
