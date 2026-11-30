import 'package:equatable/equatable.dart';

import '../../../auth/data/models/listing_consent.dart';
import '../../../auth/data/models/user_role.dart';

/// Kullanıcı ayarları ekranı (25) için bildirim ve gizlilik tercih modeli.
class AppSettings extends Equatable {
  const AppSettings({
    required this.uid,
    required this.role,
    this.notificationsEnabled = true,
    this.consentListing,
  });

  final String uid;
  final UserRole role;
  final bool notificationsEnabled;
  final ListingConsent? consentListing;

  /// Gizlilik (kayıtlı iş arayanlar listesinde görünme) ayarı yalnızca iş arayana açıktır.
  bool get canManageListingConsent => role == UserRole.jobSeeker;

  bool get isListingVisible => consentListing?.accepted == true;

  AppSettings copyWith({
    String? uid,
    UserRole? role,
    bool? notificationsEnabled,
    Object? consentListing = _settingsModelUnset,
  }) {
    return AppSettings(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      consentListing: identical(consentListing, _settingsModelUnset)
          ? this.consentListing
          : consentListing as ListingConsent?,
    );
  }

  @override
  List<Object?> get props => [
        uid,
        role,
        notificationsEnabled,
        consentListing,
      ];
}

const Object _settingsModelUnset = Object();
