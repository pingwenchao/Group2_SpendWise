import 'currency_config.dart';
import 'model_parsers.dart';

/// Subscription tier demonstrated via an in-app switch (no payment gateway required).
enum PlanTier {
  free,
  pro,
  ultra;

  String get label => switch (this) {
        PlanTier.free => 'Free',
        PlanTier.pro => 'Pro',
        PlanTier.ultra => 'Ultra',
      };

  bool get isProOrAbove => this == PlanTier.pro || this == PlanTier.ultra;

  bool get isUltra => this == PlanTier.ultra;

  static PlanTier fromStorage(String? raw) => switch (raw?.toLowerCase()) {
        'ultra' => PlanTier.ultra,
        'pro' => PlanTier.pro,
        _ => PlanTier.free,
      };
}

/// Shared user profile contract synced between Auth, SQLite, and Firestore.
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final PlanTier planTier;
  final bool emailVerified;
  final bool syncReceiptThumbnails;
  final String currencyCode;
  final String? localeCode;
  final String? bio;
  final String? avatarPreset;
  final String? avatarBase64;
  final int updatedAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.planTier = PlanTier.free,
    this.emailVerified = false,
    this.syncReceiptThumbnails = false,
    this.currencyCode = CurrencyCatalog.defaultCode,
    this.localeCode,
    this.bio,
    this.avatarPreset,
    this.avatarBase64,
    required this.updatedAt,
  });

  /// Returns `true` for Pro and Ultra tiers (backward-compatible helper).
  bool get isPro => planTier.isProOrAbove;

  bool get isUltra => planTier.isUltra;

  bool get isFree => planTier == PlanTier.free;

  static String? normalizeLocaleCode(String? raw) {
    final lower = raw?.trim().toLowerCase() ?? '';
    if (lower.startsWith('zh')) return 'zh';
    if (lower.startsWith('en')) return 'en';
    return null;
  }

  static String? _cleanNullable(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  UserProfile copyWith({
    String? name,
    String? email,
    PlanTier? planTier,
    bool? emailVerified,
    bool? syncReceiptThumbnails,
    String? currencyCode,
    String? localeCode,
    bool clearLocaleCode = false,
    String? bio,
    bool clearBio = false,
    String? avatarPreset,
    bool clearAvatarPreset = false,
    String? avatarBase64,
    bool clearAvatarBase64 = false,
    int? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      planTier: planTier ?? this.planTier,
      emailVerified: emailVerified ?? this.emailVerified,
      syncReceiptThumbnails:
          syncReceiptThumbnails ?? this.syncReceiptThumbnails,
      currencyCode: currencyCode != null
          ? CurrencyCatalog.normalizeCode(currencyCode)
          : this.currencyCode,
      localeCode: clearLocaleCode
          ? null
          : (localeCode != null
              ? normalizeLocaleCode(localeCode)
              : this.localeCode),
      bio: clearBio ? null : (bio != null ? _cleanNullable(bio) : this.bio),
      avatarPreset: clearAvatarPreset
          ? null
          : (avatarPreset != null
              ? _cleanNullable(avatarPreset)
              : this.avatarPreset),
      avatarBase64: clearAvatarBase64
          ? null
          : (avatarBase64 != null
              ? _cleanNullable(avatarBase64)
              : this.avatarBase64),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'planTier': planTier.name,
        'emailVerified': emailVerified ? 1 : 0,
        'syncReceiptThumbnails': syncReceiptThumbnails ? 1 : 0,
        'currencyCode': CurrencyCatalog.normalizeCode(currencyCode),
        'localeCode': normalizeLocaleCode(localeCode),
        'bio': _cleanNullable(bio),
        'avatarPreset': _cleanNullable(avatarPreset),
        'avatarBase64': _cleanNullable(avatarBase64),
        'updatedAt': updatedAt,
      };

  Map<String, dynamic> toFirestoreMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'planTier': planTier.name,
        'emailVerified': emailVerified,
        'syncReceiptThumbnails': syncReceiptThumbnails,
        'currencyCode': CurrencyCatalog.normalizeCode(currencyCode),
        'localeCode': normalizeLocaleCode(localeCode),
        'bio': _cleanNullable(bio),
        'avatarPreset': _cleanNullable(avatarPreset),
        'avatarBase64': _cleanNullable(avatarBase64),
        'updatedAt': updatedAt,
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final rawName = parseString(map['name']).trim();
    return UserProfile(
      uid: parseString(map['uid']),
      name: rawName.isNotEmpty ? rawName : 'Student',
      email: parseString(map['email']),
      planTier: PlanTier.fromStorage(parseNullableString(map['planTier'])),
      emailVerified: parseBool(map['emailVerified']),
      syncReceiptThumbnails: parseBool(map['syncReceiptThumbnails']),
      currencyCode:
          CurrencyCatalog.normalizeCode(parseNullableString(map['currencyCode'])),
      localeCode: normalizeLocaleCode(parseNullableString(map['localeCode'])),
      bio: _cleanNullable(parseNullableString(map['bio'])),
      avatarPreset: _cleanNullable(parseNullableString(map['avatarPreset'])),
      avatarBase64: _cleanNullable(parseNullableString(map['avatarBase64'])),
      updatedAt: parseEpochMs(map['updatedAt']),
    );
  }
}
