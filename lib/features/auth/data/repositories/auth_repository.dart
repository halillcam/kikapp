import '../models/app_user.dart';
import '../models/auth_session_user.dart';
import '../models/auth_user_bundle.dart';
import '../models/user_role.dart';

/// KİK App kimlik doğrulama ve oturum yönetimi soyut repository arayüzü.
///
/// `AuthCubit` yalnızca bu arayüze bağımlıdır; `firebase_auth`, `cloud_firestore`,
/// Google ve Apple SDK bağımlılıkları yalnızca somut implementasyonda yer alır.
abstract interface class AuthRepository {
  /// Kalıcı oturum değişikliklerini yayınlar (`FirebaseAuth.authStateChanges`).
  Stream<AuthSessionUser?> get authStateChanges;

  /// Anlık oturum kullanıcısını döndürür; oturum yoksa `null` döner.
  AuthSessionUser? get currentSession;

  /// İş arayan (`jobSeeker`) hesabı oluşturur, `users/{uid}` dokümanını yazar
  /// ve doğrulama e-postası gönderir.
  Future<AuthUserBundle> registerJobSeeker({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required bool consentAccepted,
  });

  /// İş veren (`employer`) hesabı oluşturur, `users/{uid}` dokümanını yazar
  /// ve doğrulama e-postası gönderir.
  Future<AuthUserBundle> registerEmployer({
    required String fullName,
    required String email,
    required String password,
    required String companyTitle,
    required String contactInfo,
  });

  /// E-posta ve şifre ile giriş yapar; `users/{uid}` profilini getirir.
  Future<AuthUserBundle> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Google hesabı ile giriş yapar.
  ///
  /// Mevcut kullanıcıysa Firestore profilini okur; yeni kullanıcıysa
  /// [selectedRole] (`jobSeeker` veya `employer`) ile doküman oluşturur.
  Future<AuthUserBundle> signInWithGoogle({
    required UserRole selectedRole,
    bool consentAccepted = false,
  });

  /// Apple hesabı ile giriş yapar.
  ///
  /// Mevcut kullanıcıysa Firestore profilini okur; yeni kullanıcıysa
  /// [selectedRole] (`jobSeeker` veya `employer`) ile doküman oluşturur.
  Future<AuthUserBundle> signInWithApple({
    required UserRole selectedRole,
    bool consentAccepted = false,
  });

  /// Şifre sıfırlama bağlantısı gönderir.
  Future<void> sendPasswordResetEmail(String email);

  /// Aktif kullanıcıya doğrulama e-postası gönderir.
  Future<void> sendEmailVerification();

  /// Firebase oturum bilgisini yeniler (`reload`) ve güncel oturumu döndürür.
  Future<AuthSessionUser?> reloadCurrentUser();

  /// Firestore `users/{uid}` profil dokümanını tek `get()` okumasıyla getirir.
  Future<AppUser?> getUserProfile(String uid);

  /// Mevcut şifreyi yeniden doğrulayıp (`reauthenticate`) şifreyi günceller.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Aktif oturumu kapatır.
  Future<void> signOut();
}
