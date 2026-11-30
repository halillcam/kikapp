# Faz 4 — Ortak Widget'lar + Auth & İş Arayan UI (Stitch MCP)

Önce oku:
- `/home/halil/Desktop/projects/kikapp/ROADMAP.md`
- `/home/halil/Desktop/kikapp_techinal_document.txt`

## Kurallar & Sınırlar
- Tam otonom çalış; soru sormadan uçtan uca tamamla.
- UI tasarımları **Stitch'te hazır** -> Stitch MCP bağlayarak ilgili ekranları birebir incele ve koda geçir.
- Kapsam: SADECE Faz 4 (`lib/core/widgets/`, routing + 5 sekmeli alt menü, Auth + İş Arayan + Ortak ekranlar). İş Veren (18-23, 26-27, 29) ve Kampanyacı (32-34) ekranlarını Faz 5'e bırak.
- Renk, boşluk, font, stil, metin için SADECE `lib/core/constants/{colors,paddings,fonts,styles,strings}.dart` kullan; hardcoded değer yazma.
- Büyük widget'ları ayrı dosyalara böl (`lib/core/widgets/` ve `features/<f>/presentation/widgets/`).
- UI içinde doğrudan Repository/Firestore çağrısı yasak; sadece Cubit state + metotları.
- Alt menü `IndexedStack` + üst seviye `BlocProvider` ile state koru (sekme değişince yeniden okuma yok).
- `git commit` / `git push` YAPMA.

## Teslimatlar

### 1. Ortak Widget Kütüphanesi (`lib/core/widgets/`)
- `profile_card.dart`, `job_card.dart`, `daily_job_card.dart`, `campaign_card.dart`
- `initials_avatar.dart` (fotoğraf yok, baş harflerden gri daire)
- `empty_state_view.dart` (ekran 30 boş durumlar)
- `app_button.dart`, `app_text_field.dart`, `consent_dialog.dart` (KVKK aydınlatma + açık rıza)
- `status_badge.dart`, `loading_view.dart`, `error_view.dart`

### 2. Routing & Ana Kabuk
- `lib/core/routing/app_router.dart` (veya `app.dart` içinde merkezi yönlendirme): `AuthCubit` state'ine göre otomatik yönlendirme (`unauthenticated`, `needsEmailVerification`, `needsProfessionSetup`, `jobSeeker`, `employer` placeholder, `campaignPartner` placeholder).
- İş arayan 5 sekmeli alt menü (`IndexedStack`): `İlanlar` (üst sekme: Normal / Günlük İşler), `Başvurularım`, `Kampanyalar` (yeni kampanya nokta rozeti), `Bildirimler` (okunmamış sayısı rozeti), `Profil`.

### 3. Ekranlar (v1 Ekran 1–17, 24, 25, 28, 30, 31)
- Auth: 1 Kayıt (2 sekme: İş arayan + açık rıza / İş veren, Google + Apple), 2 Giriş, 3 Şifremi Unuttum, 4 Mail Doğrulama (60 sn sayaç + spam notu).
- İş Arayan:
  - 5 Profil tamamlama / meslek + alt kategori seçimi (max 2 meslek sayacı, satır altı açılır alt kategoriler)
  - 6 & 16 CV Girme / Güncelleme (son 3 iş `+` dinamik alan, onay dialog'u + tik animasyonu)
  - 7-9 İş İlanları (sayfalamalı `ListView.builder` + pull-to-refresh + "Başvurdunuz" bilgisi), İlan Detay, Başvuru dialog'u (CV kontrolü + bilgi paylaşım onayı)
  - 10-11 Başvurularım + Detay (Beklemede/Onay/Red + iş veren mesajı)
  - 12-14 Günlük İşler (İlanlar üst sekmesi), Günlük İş Detay (gereksinim tikleri -> tümü işaretlenince Başvur aktif), Günlük İş Başvuru dialog'u (eksik ad soyad / telefon içi giriş + onay)
  - 15 & 17 Profil (CV kartı, "Telefon Ekle" / "Ad Soyad Ekle" boş durumları, meslek düzenleme) + Kullanıcı Bilgileri Güncelleme (`verifyBeforeUpdateEmail` bilgisi)
- Ortak: 24 Bildirimler + Detay, 25 Ayarlar (bildirim, iş arayan KVKK gizlilik anahtarı + onay dialog'u, çıkış), 28 İlan Şikayet Et bottom sheet (300 krk), 30 Boş durumlar, 31 Kampanyalar listesi (detay/QR yok, ödeme sırasında gösterim notu).

## Doğrulama
- Kritik ekran ve ortak widget'lar için widget testleri ekle.
- `/home/halil/Development/Flutter/flutter/bin/flutter analyze` -> 0 hata / 0 uyarı.
- `/home/halil/Development/Flutter/flutter/bin/flutter test` -> tüm testler yeşil.
- Kısa özet raporla bitir; commit/push yapma.
