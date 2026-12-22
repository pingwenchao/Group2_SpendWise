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
    final rawVerified = map['emailVerified'];
    final rawThumbs = map['syncReceiptThumbnails'];
    return UserProfile(
      uid: map['uid'] as String,
      name: (map['name'] as String?)?.trim().isNotEmpty == true
          ? (map['name'] as String).trim()
          : 'Student',
      email: (map['email'] as String?) ?? '',
      planTier: PlanTier.fromStorage(map['planTier'] as String?),
      emailVerified: rawVerified == true || rawVerified == 1,
      syncReceiptThumbnails: rawThumbs == true || rawThumbs == 1,
      updatedAt: (map['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }
}
