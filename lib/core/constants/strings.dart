/// KİK App merkezi metin sabitleri.
/// Tüm kullanıcı arayüzü metinleri, hata mesajları, doğrulama uyarıları ve
/// KVKK taslak metinleri tek merkezden yönetilir.
abstract final class AppStrings {
  // Uygulama genel
  static const String appName = 'KİK';
  static const String appTagline = 'İş arayan, iş veren ve fırsatlar tek yerde.';
  static const String loading = 'Yükleniyor...';
  static const String retry = 'Tekrar Dene';
  static const String cancel = 'Vazgeç';
  static const String confirm = 'Onayla';
  static const String save = 'Kaydet';
  static const String saveChanges = 'Değişiklikleri Kaydet';
  static const String update = 'Güncelle';
  static const String delete = 'Sil';
  static const String close = 'Kapat';
  static const String send = 'Gönder';
  static const String continueText = 'Devam Et';
  static const String skip = 'Şimdi Değil';
  static const String notAdded = 'Eklenmedi';
  static const String other = 'Diğer';
  static const String foundationPlaceholderTitle = 'KİK App';
  static const String foundationPlaceholderSubtitle =
      'Faz 1 altyapısı hazır. Ekranlar sonraki fazlarda eklenecek.';

  // Roller
  static const String roleJobSeeker = 'İş Arayan';
  static const String roleEmployer = 'İş Veren';
  static const String roleCampaignPartner = 'Kampanyacı';

  // Alt menü sekmeleri — İş Arayan (5 sekme)
  static const String navJobs = 'İlanlar';
  static const String navMyApplications = 'Başvurularım';
  static const String navCampaigns = 'Kampanyalar';
  static const String navNotifications = 'Bildirimler';
  static const String navProfile = 'Profil';

  // Alt menü sekmeleri — İş Veren (5 sekme)
  static const String navMyJobs = 'İlanlarım';
  static const String navJobSeekers = 'İş Arayanlar';
  static const String navAccount = 'Hesap';

  // Kampanyacı tek ekran
  static const String navMyCampaigns = 'Kampanyalarım';

  // Kimlik doğrulama (Ekran 1-4)
  static const String loginTitle = 'Giriş Yap';
  static const String registerTitle = 'Kayıt Ol';
  static const String forgotPasswordTitle = 'Şifremi Unuttum';
  static const String emailVerificationTitle = 'E-posta Doğrulama';
  static const String emailLabel = 'E-posta';
  static const String emailHint = 'ornek@eposta.com';
  static const String passwordLabel = 'Şifre';
  static const String passwordHint = 'En az 6 karakter';
  static const String passwordConfirmLabel = 'Şifre Tekrar';
  static const String fullNameLabel = 'Ad Soyad';
  static const String fullNameHint = 'Adınız ve soyadınız';
  static const String firstNameLabel = 'Ad';
  static const String lastNameLabel = 'Soyad';
  static const String phoneLabel = 'Cep Telefonu';
  static const String phoneHint = '05XX XXX XX XX';
  static const String companyTitleLabel = 'Firma Ünvanı';
  static const String companyTitleHint = 'Vergi levhasındaki firma ünvanı';
  static const String contactInfoLabel = 'İletişim Bilgisi';
  static const String contactInfoHint = 'Telefon veya iletişim bilgisi';
  static const String continueWithGoogle = 'Google ile Devam Et';
  static const String continueWithApple = 'Apple ile Devam Et';
  static const String resetPasswordButton = 'Sıfırla';
  static const String resetPasswordDialogTitle = 'Talebiniz Alındı';
  static const String resetPasswordDialogBody =
      'Şifre sıfırlama bağlantısı e-posta adresinize gönderildi. Lütfen gelen kutunuzu ve spam klasörünüzü kontrol edin.';
  static const String emailVerificationDescription =
      'Devam etmek için e-posta adresinize gönderilen doğrulama bağlantısına tıklayın.';
  static const String emailVerificationSpamNote =
      'E-posta gelmediyse spam klasörünü kontrol et.';
  static const String resendVerificationEmail = 'Tekrar Gönder';
  static const String checkVerificationStatus = 'Doğruladım, Devam Et';
  static const String logout = 'Çıkış Yap';
  static const String changePassword = 'Şifre Değiştir';

  // Meslek ve alt kategori seçimi (Ekran 5)
  static const String selectProfessionsTitle = 'Meslek Seçimi';
  static const String selectProfessionsSubtitle =
      'En fazla 2 meslek seçebilirsin. Alt kategori seçimi isteğe bağlıdır; seçmezsen o mesleğin tüm ilanlarını görürsün.';
  static const String maxProfessionsReached =
      'En fazla 2 meslek seçebilirsin.';
  static const String subCategoryOptionalHint =
      'Alt kategori (isteğe bağlı, çoklu seçim)';
  static const String subCategoryRequiredHint = 'Alt kategori seçin (zorunlu)';
  static String selectedProfessionsCount(int count, int max) =>
      '$count/$max seçildi';

  // CV (Ekran 6 & 16)
  static const String createCvTitle = 'CV Oluştur';
  static const String updateCvTitle = 'CV Güncelle';
  static const String cvSavedStatus = 'CV bilgilerin kayıtlı';
  static const String cvNotCreatedTitle = 'Henüz CV girmedin';
  static const String cvNotCreatedDescription =
      'CV girerek iş verenlere kendini tanıtabilirsin. Günlük işler için CV gerekmez.';
  static const String cvCreateButton = 'CV Gir';
  static const String cvUpdateButton = 'CV Güncelle';
  static const String cvRequiredDialogTitle = 'CV Gerekli';
  static const String cvRequiredDialogBody =
      'Normal iş ilanlarına başvurmak için önce CV bilgilerini girmelisin.';
  static const String cvLastThreeJobsTitle = 'Son 3 İş Deneyimi';
  static const String cvAddJobButton = 'İş Deneyimi Ekle';
  static const String cvCompanyLabel = 'Firma Adı';
  static const String cvDurationLabel = 'Çalışma Süresi';
  static const String cvSkillsLabel = 'Bildiği Programlar / Servisler / Paketler';
  static const String cvUpdateConfirmTitle = 'CV Güncellensin mi?';
  static const String cvUpdateConfirmBody =
      'Girdiğin yeni bilgiler profiline kaydedilecek.';

  // İlanlar & Günlük İşler (Ekran 7-9, 12-14, 20, 23, 27)
  static const String normalJobsTab = 'Normal İlanlar';
  static const String dailyJobsTab = 'Günlük İşler';
  static const String partTimeLabel = 'Part time';
  static const String fullTimeLabel = 'Full time';
  static const String jobStatusOpen = 'Açık';
  static const String jobStatusClosed = 'Kapalı';
  static const String alreadyAppliedBadge = 'Bu ilana başvurdunuz';
  static const String alreadyAppliedButton = 'Başvurdunuz';
  static const String applyButton = 'İlana Başvur';
  static const String applyDailyJobButton = 'Başvur';
  static const String createJobTitle = 'İlan Oluştur';
  static const String editJobTitle = 'İlanı Düzenle';
  static const String editJobCategoryLockedNote =
      'Meslek, alt kategori ve ilan tipi yayınlandıktan sonra değiştirilemez.';
  static const String closeJobAction = 'İlanı Kapat';
  static const String reopenJobAction = 'Yeniden Yayınla';
  static const String closeJobConfirmTitle = 'İlanı kapatmak istiyor musun?';
  static const String closeJobConfirmBody =
      'Kapalı ilan iş arayanlara gösterilmez. Mevcut başvurular korunur.';
  static const String dailyBudgetLabel = 'Günlük Ücret / Bütçe';
  static const String locationLabel = 'Konum';
  static const String timeRangeLabel = 'Saat Aralığı';
  static const String requirementsTitle = 'Gereksinimler';
  static const String requirementsCheckHint =
      'Başvurmak için tüm gereksinimleri sağladığını işaretlemelisin.';
  static const String dailyJobContactInfoNote =
      'İş veren seninle bu numaradan iletişime geçecek. Girdiğin bilgiler profiline de kaydedilir.';

  // Başvurularım & Başvuranlar (Ekran 10-11, 22)
  static const String applicationStatusPending = 'Beklemede';
  static const String applicationStatusApproved = 'Onay';
  static const String applicationStatusRejected = 'Red';
  static const String approveAction = 'Onay';
  static const String rejectAction = 'Red';
  static const String employerFeedbackLabel = 'Geri Bildirim Mesajı';
  static const String employerFeedbackHint =
      'Başvurana iletilecek mesajınızı yazın';
  static const String applicantsTitle = 'İlana Başvuranlar';

  // Profil & Hesap (Ekran 15, 17, 26)
  static const String addPhoneButton = 'Telefon Ekle';
  static const String addFullNameButton = 'Ad Soyad Ekle';
  static const String phoneRequiredForDailyJobsHint =
      'Günlük işlere başvurmak için telefon numaran gerekli.';
  static const String updateUserInfoTitle = 'Bilgileri Güncelle';
  static const String companyInfoCardTitle = 'Firma Bilgileri';
  static const String subscriptionCardTitle = 'Abonelik';
  static const String accountSecurityCardTitle = 'Hesap Güvenliği';
  static const String noActiveSubscription = 'Aktif paketin yok';
  static const String viewPlansButton = 'Paketleri Gör';
  static const String managePlanButton = 'Paketi Yönet';

  // Abonelik & Mock Ödeme (Ekran 18-19, 29)
  static const String subscriptionPopupTitle = 'İş Veren Abonelik Planları';
  static const String subscriptionRequiredForJobs =
      'İlan vermek ve kayıtlı iş arayanları görmek için aktif bir aboneliğin olmalıdır.';
  static const String subscriptionLockedJobSeekersTitle =
      'Kayıtlı iş arayanları görmek için abonelik gerekli';
  static const String subscriptionLockedJobSeekersSubtitle =
      'Abone olarak açık rıza veren iş arayanların CV ve iletişim bilgilerini görüntüleyebilirsin.';
  static const String paymentTitle = 'Ödeme';
  static const String subscribeButton = 'Abone Ol';
  static const String mockPaymentNotice =
      'MVP demo sürümü: Gerçek ücret tahsil edilmez, abonelik test amaçlı anında aktif olur.';

  // Kampanyalar (Ekran 31-34)
  static const String campaignsInfoBanner =
      'İndirimden yararlanmak için ödeme sırasında KİK uygulamasını göster.';
  static const String campaignMonthlyQuotaTitle = 'Aylık Kampanya Hakkı';
  static String campaignQuotaRemaining(int remaining) =>
      'Bu ay $remaining hakkın kaldı.';
  static const String campaignQuotaExhausted =
      'Bu ay 3 kampanya hakkını kullandın. Hakkın yeni ay başında yenilenir.';
  static const String createCampaignTitle = 'Kampanya Oluştur';
  static const String publishCampaignButton = 'Kampanyayı Yayınla';
  static const String campaignProductLabel = 'Ürün / Kampanya Konusu';
  static const String campaignProductHint =
      'Örn: Tüm tatlılarda, Dondurmada (ek ile yazın)';
  static const String campaignDiscountLabel = 'İndirim Oranı (%)';
  static const String campaignEndDateLabel = 'Bitiş Tarihi (en fazla 30 gün)';
  static const String campaignPreviewTitle = 'Kart Önizlemesi';
  static const String deleteCampaignConfirmTitle =
      'Kampanyayı silmek istiyor musun?';
  static const String deleteCampaignConfirmBody =
      'Kampanya kullanıcılardan hemen kalkar. Silinen kampanya aylık hakkını geri vermez.';
  static String campaignTextFormat(String product, int discountPercent) =>
      '$product %$discountPercent indirim';

  // Şikayet (Ekran 28)
  static const String reportJobTitle = 'İlanı Şikayet Et';
  static const String reportNoteLabel = 'Açıklama (isteğe bağlı)';
  static const String reportNoteHint = 'En fazla 300 karakter';
  static const String reportSuccessMessage = 'Şikayetin alındı';
  static const List<String> reportReasons = [
    'Sahte veya yanıltıcı ilan',
    'Uygunsuz içerik',
    'Ücret veya çalışma koşulları gerçeği yansıtmıyor',
    'Dolandırıcılık şüphesi',
    'Diğer',
  ];

  // Ayarlar & Gizlilik (Ekran 25)
  static const String settingsTitle = 'Ayarlar';
  static const String notificationsSettingTitle = 'Bildirimler';
  static const String privacySectionTitle = 'Gizlilik';
  static const String listingConsentSwitchTitle =
      'Kayıtlı iş arayanlar listesinde görün';
  static const String revokeConsentDialogTitle = 'Açık Rızayı Geri Al';
  static const String revokeConsentDialogBody =
      'Bilgilerin kayıtlı iş arayanlar listesinden hemen kaldırılır. Daha önce yaptığın başvurular etkilenmez.';

  // Boş durum ekranları (Ekran 30)
  static const String emptyJobsTitle = 'Uygun ilan bulunamadı';
  static const String emptyJobsSubtitle =
      'Seçtiğin meslek ve alt kategorilerde henüz aktif ilan yok.';
  static const String emptyJobsAction = 'Mesleklerimi Düzenle';

  static const String emptyApplicationsTitle = 'Henüz başvurun yok';
  static const String emptyApplicationsSubtitle =
      'Sana uygun ilanları inceleyip hemen başvurabilirsin.';
  static const String emptyApplicationsAction = 'İlanlara Git';

  static const String emptyNotificationsTitle = 'Bildirim yok';
  static const String emptyNotificationsSubtitle =
      'Yeni gelişmeler olduğunda burada göreceksin.';

  static const String emptyMyJobsTitle = 'Henüz ilanın yok';
  static const String emptyMyJobsSubtitle =
      'İlk ilanını oluşturarak iş arayanlara ulaşabilirsin.';
  static const String emptyMyJobsAction = 'İlan Ver';

  static const String emptyApplicantsTitle = 'Henüz başvuran yok';
  static const String emptyApplicantsSubtitle =
      'İlanına başvuru geldiğinde burada listelenecek.';

  static const String emptyJobSeekersTitle = 'Kayıtlı iş arayan yok';
  static const String emptyJobSeekersSubtitle =
      'Açık rıza veren iş arayanlar burada listelenecek.';

  static const String emptyCampaignsTitle = 'Aktif kampanya yok';
  static const String emptyCampaignsSubtitle =
      'Anlaşmalı işletmelerin yeni fırsatları eklendiğinde burada görünür.';

  static const String emptyMyCampaignsTitle = 'Henüz kampanyan yok';
  static const String emptyMyCampaignsSubtitle =
      'Yeni kampanya oluşturarak KİK kullanıcılarına ulaşabilirsin.';
  static const String emptyMyCampaignsAction = 'Kampanya Oluştur';

  // Doğrulama (Validator) mesajları
  static const String validationRequired = 'Bu alan zorunludur.';
  static String validationFieldRequired(String fieldName) =>
      '$fieldName alanı zorunludur.';
  static const String validationInvalidEmail =
      'Geçerli bir e-posta adresi girin.';
  static const String validationPasswordTooShort =
      'Şifre en az 6 karakter olmalıdır.';
  static const String validationPasswordMismatch = 'Şifreler eşleşmiyor.';
  static const String validationFullNameMinTwoWords =
      'Ad ve soyadınızı en az iki kelime olarak girin.';
  static const String validationInvalidTurkishPhone =
      'Geçerli bir Türkiye cep telefonu girin (05XX XXX XX XX).';
  static const String validationInvalidDiscount =
      'İndirim oranı 1 ile 100 arasında tam sayı olmalıdır.';
  static const String validationEndDateRequired = 'Bitiş tarihi seçmelisin.';
  static const String validationEndDateMustBeFuture =
      'Bitiş tarihi bugünden sonraki bir tarih olmalıdır.';
  static const String validationEndDateMax30Days =
      'Bitiş tarihi bugünden itibaren en fazla 30 gün sonrası olabilir.';
  static const String validationReportNoteTooLong =
      'Açıklama en fazla 300 karakter olabilir.';
  static const String validationInvalidNumber = 'Geçerli bir sayı girin.';

  // Hata mesajları (Failure / ErrorMapper)
  static const String errorGeneric =
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
  static const String errorNetwork =
      'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip tekrar deneyin.';
  static const String errorTimeout =
      'İstek zaman aşımına uğradı. Lütfen tekrar deneyin.';
  static const String errorPermissionDenied =
      'Bu işlem için yetkiniz bulunmuyor.';
  static const String errorUnauthenticated =
      'Devam etmek için oturum açmanız gerekiyor.';
  static const String errorNotFound = 'Aranan kayıt bulunamadı.';
  static const String errorAlreadyExists = 'Bu kayıt zaten mevcut.';
  static const String errorQuotaExceeded =
      'İşlem limitine ulaşıldı. Lütfen daha sonra tekrar deneyin.';
  static const String errorInvalidEmail = 'Geçersiz e-posta adresi.';
  static const String errorUserDisabled =
      'Bu hesap devre dışı bırakılmış. Destek ile iletişime geçin.';
  static const String errorUserNotFound =
      'Bu e-posta adresine kayıtlı kullanıcı bulunamadı.';
  static const String errorWrongPassword = 'E-posta veya şifre hatalı.';
  static const String errorEmailAlreadyInUse =
      'Bu e-posta adresi başka bir hesapta kullanılıyor.';
  static const String errorWeakPassword =
      'Şifre çok zayıf. Daha güçlü bir şifre belirleyin.';
  static const String errorTooManyRequests =
      'Çok fazla deneme yapıldı. Lütfen biraz bekleyip tekrar deneyin.';
  static const String errorRequiresRecentLogin =
      'Güvenlik nedeniyle bu işlem için yeniden giriş yapmanız gerekiyor.';
  static const String errorOperationCancelled = 'İşlem iptal edildi.';
  static const String errorPaymentFailed =
      'Ödeme işlemi tamamlanamadı. Lütfen tekrar deneyin.';

  // KVKK & Açık Rıza Taslak Metinleri (MVP Placeholder — hukuki metin yayın öncesi güncellenir)
  static const String consentListingVersion = 'v1.0-mvp';

  static const String kvkkClarificationTitle = 'KVKK Aydınlatma Metni';
  static const String kvkkClarificationPlaceholder =
      '[TASLAK — MVP] KİK uygulaması kapsamında ad soyad, e-posta, telefon numarası, meslek tercihleri ve isteğe bağlı CV bilgileriniz; iş eşleştirme, başvuru süreçlerinin yürütülmesi ve iş verenle iletişim kurulması amaçlarıyla 6698 sayılı KVKK uyarınca işlenmektedir. Haklarınız ve detaylı veri işleme politikası yayın sürümünde güncellenecektir.';

  static const String consentListingTitle =
      'Kayıtlı İş Arayanlar Listesi Açık Rıza Metni';
  static const String consentListingPlaceholder =
      '[TASLAK — MVP] Profil ve CV bilgilerimin KİK uygulamasındaki abone iş verenlerin erişebildiği "Kayıtlı İş Arayanlar" listesinde görüntülenmesine açık rıza veriyorum. Bu rızayı dilediğim zaman Ayarlar ekranından geri alabileceğimi biliyorum.';

  static const String consentApplicationTitle = 'Bilgi Paylaşımı Onayı';
  static const String consentNormalApplicationBody =
      'Başvuruyu onayladığınızda ad soyad, iletişim ve CV bilgileriniz yalnızca bu ilanın sahibi iş verenle paylaşılacaktır. Onay vermeden başvuru yapılamaz. Başvurmak istediğinizden emin misiniz?';
  static const String consentDailyApplicationBody =
      'Başvuruyu onayladığınızda ad soyad, cep telefonu ve meslek bilgileriniz yalnızca bu günlük iş ilanının sahibi iş verenle iletişim kurulması amacıyla paylaşılacaktır. Onay vermeden başvuru yapılamaz.';

  // Faz 4 — Ekran & Bileşen Metinleri (Stitch uyumlu)
  static const String appVersionLabel = 'KİK v1.0.0';
  static const String editAction = 'Düzenle';
  static const String okAction = 'Tamam';
  static const String backToLogin = 'Giriş Ekranına Dön';
  static const String signInWithDifferentAccount =
      'Farklı bir hesapla giriş yap';
  static const String orSeparator = 'veya';

  // Auth ekran başlık ve alt metinleri (Ekran 1-4)
  static const String registerHeading = 'Hesap Oluştur';
  static const String registerSubtitle =
      'Hemen kayıt ol, sana uygun işleri keşfet.';
  static const String registerEmployerSubtitle =
      'Firma hesabını oluştur, ilan ver ve adaylarla buluş.';
  static const String alreadyHaveAccount = 'Zaten hesabın var mı?';
  static const String loginHeading = 'Tekrar Hoş Geldin';
  static const String loginSubtitle = 'Hesabına giriş yap.';
  static const String dontHaveAccount = 'Hesabın yok mu?';
  static const String forgotPasswordSubtitle =
      'Kayıtlı e-posta adresini gir, şifre sıfırlama bağlantısını gönderelim.';
  static const String verifyEmailHeading = 'E-postanı doğrula';
  static String verifyEmailSentTo(String email) =>
      '$email adresine bir doğrulama bağlantısı gönderdik. Bağlantıya tıklayarak hesabını doğrula.';
  static String resendVerificationCountdown(int seconds) =>
      'Tekrar Gönder ($seconds sn)';
  static const String emailNotVerifiedYetMessage =
      'E-postan henüz doğrulanmamış görünüyor. Gelen kutunu ve spam klasörünü kontrol edip bağlantıya tıkla.';
  static const String registerConsentCheckbox =
      'Bilgilerimin, abone iş verenler tarafından görüntülenmesine açık rıza veriyorum.';
  static const String readConsentTextLink = 'Açık Rıza Metni';
  static const String readKvkkTextLink = 'KVKK Aydınlatma Metni';
  static const String readShareConsentLink = 'Onay metnini oku';

  // Meslek & Alt Kategori Seçimi (Ekran 5)
  static const String selectProfessionsHeading = 'Mesleğini Seç';
  static const String searchProfessionsHint = 'Meslek veya alt kategori ara...';
  static const String professionListSectionLabel = 'MESLEK LİSTESİ';
  static const String maxProfessionsBanner =
      'Maksimum meslek sayısına ulaştın.';
  static const String subCategoriesOptionalLabel =
      'Alt kategoriler (isteğe bağlı)';
  static const String professionsUpdatedMessage = 'Meslek tercihlerin güncellendi.';

  // CV (Ekran 6 & 16)
  static const String cvSectionTitle = 'CV';
  static const String cvPersonalInfoSection = 'KİŞİSEL BİLGİLER';
  static const String cvExperiencesSection = 'SON 3 İŞ DENEYİMİ';
  static const String cvProfessionLabel = 'Meslek';
  static const String cvSubProfessionLabel = 'Alt Kategori (İsteğe Bağlı)';
  static const String cvDurationHint = 'Örn: 2 yıl, 2023 - 2025';
  static const String cvSkillsHint = 'Örn: Flutter, Dart, Firebase, Git';
  static const String cvCompanyHint = 'Örn: Teknoloji A.Ş.';
  static const String cvSavedSuccessTitle = 'CV Kaydedildi';
  static const String cvUpdatedSuccessTitle = 'CV Güncellendi';
  static const String cvSavedSuccessSubtitle =
      'Özgeçmiş bilgilerin profiline güvenle kaydedildi. Artık tüm normal iş ilanlarına başvurabilirsin.';
  static const String cvRemoveExperienceTooltip = 'Deneyimi Kaldır';
  static String cvExperienceIndexTitle(int index) => '$index. İş Deneyimi';
  static String cvLastUpdated(String date) => 'Son güncelleme: $date';
  static const String cvNoExperienceHint =
      'İstersen son 3 iş deneyimini "+" butonuyla ekleyebilirsin.';

  // İş İlanları & Günlük İşler (Ekran 7-9, 12-14)
  static const String jobsFeedHeading = 'Sana Uygun İşler';
  static const String jobsTopTabNormal = 'İş İlanları';
  static const String jobsTopTabDaily = 'Günlük İşler';
  static const String jobDetailTitle = 'İlan Detayı';
  static const String dailyJobDetailTitle = 'Günlük İş Detayı';
  static const String jobDescriptionSection = 'İş Tanımı';
  static const String salaryRangeSection = 'Maaş Aralığı';
  static const String workTypeSection = 'Çalışma Şekli';
  static const String professionCategorySection = 'Meslek & Kategori';
  static const String dailyJobTag = 'Günlük İş';
  static const String dailyBudgetPerDaySuffix = '/ gün';
  static const String applyConfirmTitle = 'Başvurmak istediğinizden emin misiniz?';
  static const String shareConsentCheckboxLabel =
      'Bilgilerimin bu ilanın sahibi ile paylaşılmasını onaylıyorum.';
  static const String shareConsentRequiredWarning =
      'Onay vermezseniz başvuru yapılamaz, çünkü iş veren bilgilerinizi göremez.';
  static const String dailyApplyIntro =
      'Ad soyad, telefon ve meslek bilgilerin bu ilanın sahibi iş verene gönderilecek. Bu ilan için CV gerekmez.';
  static const String applicationSubmittedSuccess =
      'Başvurun iş verene iletildi.';
  static const String reportJobMenuItem = 'Şikayet Et';
  static const String goToCvButton = 'CV Gir';
  static const String emptyDailyJobsTitle = 'Aktif günlük iş bulunamadı';
  static const String emptyDailyJobsSubtitle =
      'Şu an uygun günlük iş ilanı yok. Daha sonra tekrar kontrol edebilirsin.';

  // Başvurularım (Ekran 10-11)
  static const String myApplicationsTitle = 'Başvurularım';
  static const String myApplicationsSubtitle =
      'İş ve görev başvurularının anlık takip durumu.';
  static const String applicationDetailTitle = 'Başvuru Detayı';
  static const String applicationStatusPendingLabel = 'Beklemede';
  static const String applicationStatusApprovedLabel = 'Onaylandı';
  static const String applicationStatusRejectedLabel = 'Reddedildi';
  static const String applicationDateLabel = 'Başvuru Tarihi';
  static const String applicationTypeLabel = 'İlan Türü';
  static const String applicationTypeNormal = 'Normal İş İlanı';
  static const String applicationTypeDaily = 'Günlük İş';
  static const String employerMessageSection = 'İş Veren Mesajı';
  static const String applicationPendingInfo =
      'Başvurun iş veren tarafından inceleniyor. Yanıt geldiğinde burada ve bildirimlerinde göreceksin.';
  static const String applicationNoMessageFallback =
      'İş veren ek bir mesaj bırakmadı.';

  // Profil & Bilgi Güncelleme (Ekran 15 & 17)
  static const String profileTitle = 'Profil';
  static const String myProfessionsSection = 'Mesleklerim';
  static const String personalInfoSection = 'Kişisel Bilgiler';
  static const String noProfessionsSelectedHint = 'Henüz meslek seçmedin.';
  static const String changePasswordTitle = 'Şifre Değiştir';
  static const String currentPasswordLabel = 'Mevcut Şifre';
  static const String newPasswordLabel = 'Yeni Şifre';
  static const String newPasswordConfirmLabel = 'Yeni Şifre Tekrar';
  static const String passwordUpdatedSuccess = 'Şifren başarıyla güncellendi.';
  static const String userInfoUpdatedSuccess = 'Bilgilerin güncellendi.';
  static const String emailChangeSectionTitle = 'E-posta Değişikliği';
  static const String emailChangeInfoNote =
      'Yeni e-posta adresine doğrulama bağlantısı gönderilir. Bağlantı onaylanana kadar mevcut e-postan değişmez.';
  static const String sendEmailVerificationButton = 'Doğrulama Bağlantısı Gönder';
  static const String emailChangeSentDialogTitle =
      'Doğrulama Bağlantısı Gönderildi';
  static const String emailChangeSentDialogBody =
      'Yeni e-posta adresine bir doğrulama bağlantısı gönderdik. Bağlantıya tıklayıp onayladıktan sonra e-posta adresin güncellenecek.';
  static const String newEmailLabel = 'Yeni E-posta';
  static const String phoneOptionalHint = '05XX XXX XX XX (isteğe bağlı)';

  // Bildirimler (Ekran 24)
  static const String notificationsTitle = 'Bildirimler';
  static const String notificationDetailTitle = 'Bildirim Detayı';
  static const String notificationsSectionToday = 'BUGÜN';
  static const String notificationsSectionEarlier = 'DAHA ÖNCE';

  // Ayarlar (Ekran 25)
  static const String settingsNotificationsSection = 'BİLDİRİMLER';
  static const String settingsNotificationsSubtitle =
      'Başvuru sonuçlarını bildirim olarak al.';
  static const String settingsPrivacySection = 'GİZLİLİK';
  static const String settingsPrivacySubtitle =
      'Açıkken bilgilerin abone iş verenler tarafından görüntülenebilir. İstediğin zaman kapatabilirsin.';
  static const String settingsAccountSection = 'HESAP';
  static const String logoutConfirmTitle = 'Çıkış yapmak istiyor musun?';
  static const String logoutConfirmBody =
      'Hesabından çıkış yapılacak. İstediğin zaman tekrar giriş yapabilirsin.';

  // Kampanyalar (Ekran 31)
  static const String campaignsTitle = 'Kampanyalar';
  static const String campaignsSubtitle =
      'Anlaşmalı işletmelerde uygulamayı kullananlara özel indirimler.';
  static String campaignRemainingDaysText(int days) =>
      days <= 0 ? 'Son gün bugün' : '$days gün kaldı';

  // Şikayet (Ekran 28)
  static const String reportJobSubtitle =
      'Bu ilanda bir sorun olduğunu düşünüyorsan bize bildir.';
  static const String reportSelectReasonHint = 'Bir şikayet sebebi seçin.';

  // Faz 5 Placeholder ekranları (geriye dönük uyumluluk için tutulur)
  static const String employerPlaceholderTitle = 'İş Veren Paneli';
  static const String employerPlaceholderSubtitle =
      'İş veren ekranları (İlanlarım, İş Arayanlar, Abonelik ve Hesap) Faz 5 aşamasında eklenecek.';
  static const String campaignPartnerPlaceholderTitle = 'Kampanyalarım';
  static const String campaignPartnerPlaceholderSubtitle =
      'Kampanyacı ekranları (Kampanya Oluşturma ve Kota Takibi) Faz 5 aşamasında eklenecek.';

  // Faz 5 — İş Veren Abonelik & Ödeme (Ekran 18-19, 29)
  static const String selectPlanHeading = 'Paketini Seç';
  static const String selectPlanButton = 'Paketi Seç';
  static const String popularBadge = 'En Popüler';
  static const String selectedPlanLabel = 'Seçilen Paket';
  static const String totalLabel = 'Toplam';
  static const String subscriptionActiveTitle = 'Aboneliğin aktif';
  static const String subscriptionActiveSubtitle =
      'Artık ilan verebilir ve kayıtlı iş arayanları görüntüleyebilirsin.';
  static const String subscriptionPlanLabel = 'Plan';
  static const String subscriptionActiveBadge = 'Aktif';
  static const String subscriptionRenewalPrefix = 'Yenilenme tarihi:';
  static String subscriptionDurationDays(int days) => '$days gün';
  static String subscriptionMonthlyLimitLabel(int limit) =>
      'Aylık $limit ilan hakkı';
  static const String subscriptionMonthlyUsageLabel = 'Bu ay kullanılan ilan';
  static String subscriptionMonthlyUsageCount(int used, int limit) =>
      '$used / $limit';
  static const String subscriptionRequiredForReopen =
      'Kapalı ilanı yeniden yayınlamak için aktif bir aboneliğin olmalıdır.';

  // Faz 5 — İş Veren İlanlarım & İlan Formu (Ekran 20, 23, 27)
  static const String postJobButton = 'İlan Ver';
  static const String publishJobButton = 'İlanı Yayınla';
  static const String jobTitleLabel = 'İlan Başlığı';
  static const String jobTitleHint = 'Örn: Mobil Uygulama Geliştirici';
  static const String jobShortDescLabel = 'Kısa Açıklama';
  static const String jobShortDescHint = 'Kart üzerinde görünecek kısa özet';
  static const String jobDetailLabel = 'İlan Detayı';
  static const String jobDetailHint =
      'İş tanımı, aranan nitelikler ve diğer gereksinimleri yaz.';
  static const String jobTypeLabel = 'İlan Tipi';
  static const String dailyJobLabel = 'Günlük İş';
  static const String professionLabel = 'Meslek';
  static const String subProfessionLabel = 'Alt Kategori';
  static const String selectProfessionHint = 'Meslek seçin';
  static const String selectSubProfessionHint = 'Alt kategori seçin';
  static const String subCategoryByProfessionHelper =
      'Seçtiğin mesleğe göre alt kategoriler listelenir.';
  static const String salaryRangeLabel = 'Maaş Aralığı';
  static const String salaryMinLabel = 'En Az';
  static const String salaryMinHint = 'Örn: ₺40.000';
  static const String salaryMaxLabel = 'En Çok';
  static const String salaryMaxHint = 'Örn: ₺55.000';
  static const String locationHint = 'Örn: Kadıköy, İstanbul';
  static const String timeRangeStartLabel = 'Başlangıç';
  static const String timeRangeStartHint = 'Örn: 09:00';
  static const String timeRangeEndLabel = 'Bitiş';
  static const String timeRangeEndHint = 'Örn: 18:00';
  static const String dailyBudgetRequiredLabel = 'Günlük Ücret (Zorunlu)';
  static const String dailyBudgetHint = 'Örn: 1800';
  static const String requirementsHelper =
      'İş arayanlar başvurmadan önce bu gereksinimleri sağladıklarını onaylayacak.';
  static const String requirementItemHint =
      'Örn: Ehliyet, kask, kendi ekipmanı';
  static const String addRequirementButton = 'Gereksinim Ekle';
  static const String removeRequirementTooltip = 'Gereksinimi Kaldır';
  static const String jobCreatedSuccess = 'İlan yayınlandı.';
  static const String jobUpdatedSuccess = 'İlan güncellendi.';
  static const String jobClosedSuccess = 'İlan kapatıldı.';
  static const String jobReopenedSuccess = 'İlan yeniden yayınlandı.';
  static const String reopenJobConfirmTitle =
      'İlanı yeniden yayınlamak istiyor musun?';
  static const String reopenJobConfirmBody =
      'İlan tekrar iş arayanların listesinde görünür hale gelir.';
  static String applicantCountText(int count) => '$count başvuru';

  // Faz 5 — İlana Başvuranlar & İnceleme (Ekran 22)
  static const String applicantsShortTitle = 'Başvuranlar';
  static const String applicantReviewTitle = 'Aday İnceleme';
  static const String applicantListSection = 'ADAY LİSTESİ';
  static String pendingApplicantsBanner(int count) =>
      '$count başvuru yanıtını bekliyor.';
  static const String pendingApplicantsExitTitle =
      'Yanıtlanmamış Başvurular Var';
  static const String pendingApplicantsExitBody =
      'Tüm bekleyen başvurulara onay veya red yanıtı vermeden bu ekrandan çıkamazsın.';
  static const String backToApplicantsButton = 'Başvurulara Dön';
  static const String approveApplicationTitle = 'Başvuruyu Onayla';
  static const String rejectApplicationTitle = 'Başvuruyu Reddet';
  static const String applicationResponseHelper =
      'Başvurana iletilecek mesajı yaz. Bu mesaj başvurunun detayında görünecek.';
  static const String approveAndSendButton = 'Onayla ve Gönder';
  static const String rejectAndSendButton = 'Reddet ve Gönder';
  static const String approveButtonLabel = 'Onayla';
  static const String rejectButtonLabel = 'Reddet';
  static const String applicationApprovedSuccess =
      'Başvuru onaylandı ve adaya bildirim gönderildi.';
  static const String applicationRejectedSuccess =
      'Başvuru reddedildi ve adaya bildirim gönderildi.';
  static const String applicantRecentJobsSection = 'SON İŞLERİ';
  static const String applicantProfessionsSection = 'MESLEKLER';
  static const String applicantNoExperienceHint =
      'Aday iş deneyimi bilgisi eklememiş.';
  static const String applicantSnapshotMissingHint =
      'Aday detay bilgisi bulunamadı.';
  static String experienceRecordCount(int count) => '$count Kayıt';

  // Faz 5 — Kayıtlı İş Arayanlar & Hesap (Ekran 21, 26, 29)
  static const String registeredJobSeekersTitle = 'Kayıtlı İş Arayanlar';
  static const String registeredJobSeekersSubtitle =
      'Bilgilerinin görüntülenmesine izin veren iş arayanlar.';
  static const String searchJobSeekersHint = 'Ad veya meslek ara...';
  static const String allProfessionsFilter = 'Tümü';
  static const String candidateDetailTitle = 'Aday Detayı';
  static const String candidateNoCvNote =
      'Bu aday henüz detaylı CV oluşturmamış. Yukarıdaki profil ve iletişim bilgilerini inceleyebilirsin.';
  static const String lockedJobSeekersBadgeTitle = 'Bu bölüm abonelere özel';
  static const String authorizedPersonLabel = 'Yetkili';

  // Faz 5 — Kampanyacı (Ekran 32-34)
  static const String activeCampaignsSection = 'Aktif Kampanyalar';
  static String activeCampaignsCount(int count) => '$count Aktif';
  static String quotaRatio(int count, int max) => '$count / $max';
  static const String companyNameLabel = 'Firma Adı';
  static const String campaignDiscountHint = '1 - 100';
  static const String campaignEndDatePickerHint = 'Tarih seçin';
  static const String campaignEndDateHelper = 'En fazla 30 gün seçebilirsin.';
  static const String campaignCreatedSuccess = 'Kampanya yayınlandı.';
  static const String campaignDeletedSuccess = 'Kampanya silindi.';
  static const String campaignPartnerPublishNote =
      'Kampanyalar yayınlandığı andan itibaren tüm KİK kullanıcıları tarafından incelenebilir.';
  static const String campaignQuotaResetNote =
      'Aylık hakkın takvim ayı başında yenilenir.';

  // Faz 6 — Özel Türkçe Takvim
  static const String calendarTitleDefault = 'Tarih Seçin';
  static const String calendarCancelButton = 'İptal';
  static const String calendarSelectButton = 'Seç';
  static const String calendarTodayButton = 'Bugün';
  static const String calendarPreviousMonthTooltip = 'Önceki ay';
  static const String calendarNextMonthTooltip = 'Sonraki ay';
  static const String calendarPreviousYearsTooltip = 'Önceki yıllar';
  static const String calendarNextYearsTooltip = 'Sonraki yıllar';
  static const String calendarSelectMonthYearTooltip = 'Ay ve yıl seç';
  static const List<String> calendarMonths = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  static const List<String> calendarMonthsShort = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
  static const List<String> calendarWeekdaysShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  // Faz 6 — CV Deneyim Tarihleri
  static const String cvStartDateLabel = 'Başlangıç Tarihi';
  static const String cvEndDateLabel = 'Bitiş Tarihi';
  static const String cvPickDateHint = 'Tarih seçin';
  static const String cvCurrentlyWorkingLabel = 'Halen çalışıyorum';
  static const String cvOngoingShort = 'Halen';
  static const String cvEndDateBeforeStartError =
      'Bitiş tarihi başlangıç tarihinden önce olamaz.';
  static String cvLegacyDurationNote(String duration) =>
      'Kayıtlı süre: $duration (Yeni tarih seçersen güncellenir)';

  // Faz 6 — Koşullu Program/Paket Bilgisi (requiresSkills)
  static const String jobRequiresSkillsTitle =
      'Program / Paket Bilgisi İstensin';
  static const String jobRequiresSkillsSubtitle =
      'Adaylardan bu ilan için bildiği program/araç bilgisi beklenir.';
  static const String jobRequiredSkillsLabel =
      'Aranan Programlar / Paketler (Opsiyonel)';
  static const String jobRequiredSkillsHint =
      'Örn: Flutter, Excel, Logo, AutoCAD';
  static const String jobRequiresSkillsBadge = 'Program / Paket Bilgisi Gerekli';
  static const String jobRequiredSkillsSection = 'Aranan Programlar / Paketler';
}
