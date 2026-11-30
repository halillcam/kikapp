import 'package:equatable/equatable.dart';

import 'listing_consent.dart';
import 'user_role.dart';

/// KİK App kullanıcı profili veri modeli (`users/{uid}`).
///
/// İş arayan (`jobSeeker`), iş veren (`employer`) ve kampanyacı
/// (`campaignPartner`) rollerinin ortak ve role özgü alanlarını taşır;
/// `auth`, `profile`, `professions` ve `settings` katmanlarında kullanılır.
class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.role,
    this.fullName = '',
    this.email = '',
    this.phone,
    this.professions = const [],
    this.subProfessions = const [],
    this.interestKeys = const [],
    this.consentListing,
    this.campaignsSeenAt,
    this.companyTitle,
    this.contactInfo,
    this.isSubscribed = false,
    this.subscriptionPlan,
    this.subscriptionEnd,
    this.companyName,
    this.notificationsEnabled = true,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final UserRole role;
  final String fullName;
  final String email;
  final String? phone;
  final List<String> professions;
  final List<String> subProfessions;
  final List<String> interestKeys;
  final ListingConsent? consentListing;
  final DateTime? campaignsSeenAt;

  // İş veren alanları
  final String? companyTitle;
  final String? contactInfo;
  final bool isSubscribed;
  final String? subscriptionPlan;
  final DateTime? subscriptionEnd;

  // Kampanyacı alanı
  final String? companyName;

  // Uygulama tercihi & zaman damgaları
  final bool notificationsEnabled;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isJobSeeker => role == UserRole.jobSeeker;
  bool get isEmployer => role == UserRole.employer;
  bool get isCampaignPartner => role == UserRole.campaignPartner;

  bool get hasProfessions => professions.isNotEmpty;
  bool get hasFullName => fullName.trim().isNotEmpty;
  bool get hasPhone => phone != null && phone!.trim().isNotEmpty;
  bool get hasListingConsent => consentListing?.accepted == true;

  bool get hasActiveSubscription {
    if (!isEmployer || !isSubscribed) return false;
    final end = subscriptionEnd;
    if (end == null) return true;
    return end.isAfter(DateTime.now());
  }

  factory AppUser.fromMap(Map<String, dynamic> map, {String? uid}) {
    final resolvedUid = (uid ?? map['uid'] as String? ?? '').trim();
    final rawConsent = map['consentListing'];
    ListingConsent? parsedConsent;
    if (rawConsent is Map<String, dynamic>) {
      parsedConsent = ListingConsent.fromMap(rawConsent);
    } else if (rawConsent is Map) {
      parsedConsent = ListingConsent.fromMap(
        Map<String, dynamic>.from(rawConsent),
      );
    }

    return AppUser(
      uid: resolvedUid,
      role: UserRole.fromValue(map['role'] as String?),
      fullName: (map['fullName'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      phone: _nullableTrimmed(map['phone']),
      professions: _parseStringList(map['professions']),
      subProfessions: _parseStringList(map['subProfessions']),
      interestKeys: _parseStringList(map['interestKeys']),
      consentListing: parsedConsent,
      campaignsSeenAt: parseModelDateTime(map['campaignsSeenAt']),
      companyTitle: _nullableTrimmed(map['companyTitle']),
      contactInfo: _nullableTrimmed(map['contactInfo']),
      isSubscribed: map['isSubscribed'] == true,
      subscriptionPlan: _nullableTrimmed(map['subscriptionPlan']),
      subscriptionEnd: parseModelDateTime(map['subscriptionEnd']),
      companyName: _nullableTrimmed(map['companyName']),
      notificationsEnabled: map['notificationsEnabled'] as bool? ?? true,
      createdAt: parseModelDateTime(map['createdAt']),
      updatedAt: parseModelDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'role': role.value,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'professions': professions,
      'subProfessions': subProfessions,
      'interestKeys': interestKeys,
      'consentListing': consentListing?.toMap(),
      'campaignsSeenAt': campaignsSeenAt,
      'companyTitle': companyTitle,
      'contactInfo': contactInfo,
      'isSubscribed': isSubscribed,
      'subscriptionPlan': subscriptionPlan,
      'subscriptionEnd': subscriptionEnd,
      'companyName': companyName,
      'notificationsEnabled': notificationsEnabled,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  AppUser copyWith({
    String? uid,
    UserRole? role,
    String? fullName,
    String? email,
    Object? phone = _userUnset,
    List<String>? professions,
    List<String>? subProfessions,
    List<String>? interestKeys,
    Object? consentListing = _userUnset,
    Object? campaignsSeenAt = _userUnset,
    Object? companyTitle = _userUnset,
    Object? contactInfo = _userUnset,
    bool? isSubscribed,
    Object? subscriptionPlan = _userUnset,
    Object? subscriptionEnd = _userUnset,
    Object? companyName = _userUnset,
    bool? notificationsEnabled,
    Object? createdAt = _userUnset,
    Object? updatedAt = _userUnset,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: identical(phone, _userUnset) ? this.phone : phone as String?,
      professions: professions ?? this.professions,
      subProfessions: subProfessions ?? this.subProfessions,
      interestKeys: interestKeys ?? this.interestKeys,
      consentListing: identical(consentListing, _userUnset)
          ? this.consentListing
          : consentListing as ListingConsent?,
      campaignsSeenAt: identical(campaignsSeenAt, _userUnset)
          ? this.campaignsSeenAt
          : campaignsSeenAt as DateTime?,
      companyTitle: identical(companyTitle, _userUnset)
          ? this.companyTitle
          : companyTitle as String?,
      contactInfo: identical(contactInfo, _userUnset)
          ? this.contactInfo
          : contactInfo as String?,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      subscriptionPlan: identical(subscriptionPlan, _userUnset)
          ? this.subscriptionPlan
          : subscriptionPlan as String?,
      subscriptionEnd: identical(subscriptionEnd, _userUnset)
          ? this.subscriptionEnd
          : subscriptionEnd as DateTime?,
      companyName: identical(companyName, _userUnset)
          ? this.companyName
          : companyName as String?,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      createdAt: identical(createdAt, _userUnset)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _userUnset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  static String? _nullableTrimmed(dynamic raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  List<Object?> get props => [
        uid,
        role,
        fullName,
        email,
        phone,
        professions,
        subProfessions,
        interestKeys,
        consentListing,
        campaignsSeenAt,
        companyTitle,
        contactInfo,
        isSubscribed,
        subscriptionPlan,
        subscriptionEnd,
        companyName,
        notificationsEnabled,
        createdAt,
        updatedAt,
      ];
}

const Object _userUnset = Object();
