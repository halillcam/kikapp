# Faz 5 — İş Veren & Kampanyacı UI + Uçtan Uca Entegrasyon (Stitch MCP)

Önce oku:
- `/home/halil/Desktop/projects/kikapp/ROADMAP.md`
- `/home/halil/Desktop/kikapp_techinal_document.txt`

## Kurallar & Sınırlar
- Tam otonom çalış; soru sormadan uçtan uca tamamla.
- UI tasarımları **Stitch'te hazır** (`Kikapp UI desing` — Monochrome Minimalist) -> Stitch MCP bağlayarak ilgili ekranları birebir incele ve Faz 4 tokenlarıyla (`colors, paddings, styles, strings`) tutarlı şekilde koda geçir.
- Kapsam: SADECE Faz 5 (İş Veren ekranları 18–23, 26, 27, 29 + Kampanyacı ekranları 32–34 + `AppRouter` placeholder'larını gerçek shell/ekranlara bağlama + `EmployersCubit` dahil kök DI entegrasyonu).
- Renk, boşluk, font, stil, metin için SADECE `lib/core/constants/` kullan.
- Büyük kart ve bileşenleri `presentation/widgets/` veya `lib/core/widgets/` altında ayır.
- UI içinde doğrudan Firestore/Auth çağrısı yasak; sadece Cubit.
- `git commit` / `git push` YAPMA.

## Teslimatlar

### 1. İş Veren Alt Menü & Ekranları (18–23, 26, 27, 29)
- 5 sekmeli alt menü (`IndexedStack`): `İlanlarım`, `İş Arayanlar`, `Kampanyalar`, `Bildirimler`, `Hesap`.
- 18 Abonelik Popup'ları (`SubscriptionPlans.all`, abonesiz giriş ve abonesiz "İlan Gir" tetiklemesi).
- 19 Ödeme Ekranı (`MockPaymentService` ile mock abonelik aktivasyonu).
- 20 & 27 İş İlanı Girme & Düzenleme:
  - Normal (Part time / Full time, maaş, uzun açıklama) ve Günlük İş (konum, saat, zorunlu bütçe, `+` dinamik gereksinimler) dinamik UI.
  - Düzenlemede meslek, alt kategori ve ilan tipi kilit ikonuyla salt okunur.
  - İlanı kapatma / yeniden yayınlama dialog'u.
- 23 İlanlarım: 3 sekme (`Günlük işler` / `Part time` / `Full time`), başvuran sayısı (`count()`), üç nokta menüsü (Düzenle / Kapat / Yeniden Yayınla).
- 22 İlana Başvuranlar: başvuran listesi, CV / `applicantSnapshot` görüntüleme, Onay / Red + zorunlu geri bildirim mesajı, bekleyen başvuru varken çıkış kontrolü (v1 kuralı).
- 21 & 29 Kayıtlı İş Arayanlar: abone iş verene sayfalamalı liste + CV detay; abone olmayana iskelet kilitli görünüm (gerçek veri çekilmez) + "Paketleri Gör".
- 26 İş Veren Hesap: baş harfli avatar, Firma Bilgileri kartı (madde 17 iş veren güncelleme ekranına gider), Abonelik kartı, Hesap Güvenliği, sağ üst Ayarlar (Gizlilik bölümü olmadan).

### 2. Kampanyacı Ekranları (32–34)
- 32 Kampanyalarım: alt menüsüz tek ekran, sağ üst Çıkış ikonu, aylık hak çubuğu (`X / 3`), aktif kampanya listesi + Sil butonu, hak dolunca pasif "Kampanya Oluştur" butonu.
- 33 Kampanya Oluştur: `companyName` önceden dolu, serbest metin ürün/konu (ek örneğiyle), indirim %1-100, tarih seçici (max +30 gün), altta canlı `CampaignCard` önizlemesi.
- 34 Kampanya Silme Dialog'u: aylık hak iade edilmez uyarısı.

### 3. Uçtan Uca Entegrasyon & Cila
- `lib/main.dart` / kök DI: tüm repository ve cubit provider'ları bağlı, 3 rolün tüm akışları kesintisiz çalışır.
- Boş durumlar, hata/loading gösterimleri, CV tik animasyonu ve geri navigasyon kontrolleri tamam.

## Doğrulama
- İş veren ve kampanyacı kritik akışları için widget testleri ekle.
- `/home/halil/Development/Flutter/flutter/bin/flutter analyze` -> 0 hata / 0 uyarı.
- `/home/halil/Development/Flutter/flutter/bin/flutter test` -> tüm testler yeşil.
- **Canlı Emülatör Testi (Zorunlu):** Kodlama ve unit/widget testler bittikten sonra Firebase Local Emulator Suite + Android Emülatörünü başlat, uygulamayı çalıştırıp İş Veren (abonelik popup -> mock ödeme -> ilan gir/düzenle -> başvuran onay/red -> kayıtlı iş arayanlar -> hesap) ve Kampanyacı (kampanya oluştur -> kota çubuğu -> silme) akışlarını canlı test et, test bitince emülatörleri temiz kapat.
- Kısa özet raporla bitir; commit/push yapma.
