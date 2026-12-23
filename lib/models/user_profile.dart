import 'model_parsers.dart';

/// Subscription tier demonstrated via an in-app switch (no payment gateway required).
enum PlanTier {
  free,
  pro;

  String get label => switch (this) {
        PlanTier.free => 'Free',
        PlanTier.pro => 'Pro',
      };

  static PlanTier fromStorage(String? raw) =>
      raw?.toLowerCase() == 'pro' ? PlanTier.pro : PlanTier.free;
}

/// Shared user profile contract synced between Auth, SQLite, and Firestore.
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final PlanTier planTier;
  final bool emailVerified;
  final bool syncReceiptThumbnails;
  final int updatedAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.planTier = PlanTier.free,
    this.emailVerified = false,
    this.syncReceiptThumbnails = false,
    required this.updatedAt,
  });

  bool get isPro => planTier == PlanTier.pro;

  UserProfile copyWith({
    String? name,
    String? email,
    PlanTier? planTier,
    bool? emailVerified,
    bool? syncReceiptThumbnails,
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
        'updatedAt': updatedAt,
      };

  Map<String, dynamic> toFirestoreMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'planTier': planTier.name,
        'emailVerified': emailVerified,
        'syncReceiptThumbnails': syncReceiptThumbnails,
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
      updatedAt: parseEpochMs(map['updatedAt']),
    );
  }
}
