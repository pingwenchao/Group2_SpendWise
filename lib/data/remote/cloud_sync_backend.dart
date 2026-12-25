import '../../models/user_profile.dart';
import '../repositories/spendwise_repository.dart';

/// Contract for SpendWise Pro incremental Cloud Backup & Sync backends.
///
/// Full receipt photos stay strictly on-device in private app storage.
/// When [includeThumbnails] is true, optional compact `<150 KB` Base64
/// thumbnails may be synced inside Firestore documents on the free Spark plan.
abstract class CloudSyncBackend {
  bool get isFirebaseBacked;

  Future<void> pushChanges({
    required UserProfile user,
    required SyncBundle bundle,
    bool includeThumbnails = false,
  });

  Future<SyncBundle> pullChanges({
    required String uid,
    required int sinceMs,
  });

  Future<UserProfile?> pullUserProfile(String uid);

  Future<void> pushUserProfile(UserProfile user);
}

/// Deterministic in-memory [CloudSyncBackend] for tests and offline demos.
class FakeCloudSyncBackend implements CloudSyncBackend {
  final Map<String, UserProfile> users = {};
  final Map<String, Map<String, dynamic>> _categories = {};
  final Map<String, Map<String, dynamic>> _transactions = {};
  final Map<String, Map<String, dynamic>> _budgets = {};
  final Map<String, Map<String, dynamic>> _goals = {};
  final Map<String, Map<String, dynamic>> _recurringRules = {};

  @override
  bool get isFirebaseBacked => false;

  @override
  Future<void> pushChanges({
    required UserProfile user,
    required SyncBundle bundle,
    bool includeThumbnails = false,
  }) async {
    users[user.uid] = user;
    final catBucket = _categories.putIfAbsent(user.uid, () => {});
    final txBucket = _transactions.putIfAbsent(user.uid, () => {});
    final budBucket = _budgets.putIfAbsent(user.uid, () => {});
    final goalBucket = _goals.putIfAbsent(user.uid, () => {});
    final recBucket = _recurringRules.putIfAbsent(user.uid, () => {});

    for (final c in bundle.categories) {
      catBucket[c.id] = c;
    }
    for (final t in bundle.transactions) {
      txBucket[t.id] = includeThumbnails ? t : t.copyWith(clearReceiptThumb: true);
    }
    for (final b in bundle.budgets) {
      budBucket[b.id] = b;
    }
    for (final g in bundle.goals) {
      goalBucket[g.id] = g;
    }
    for (final r in bundle.recurringRules) {
      recBucket[r.id] = r;
    }
  }

  @override
  Future<SyncBundle> pullChanges({
    required String uid,
    required int sinceMs,
  }) async {
    final cats = (_categories[uid]?.values ?? const [])
        .where((c) => (c.updatedAt as int) > sinceMs)
        .cast<dynamic>()
        .toList();
    final txs = (_transactions[uid]?.values ?? const [])
        .where((t) => (t.updatedAt as int) > sinceMs)
        .cast<dynamic>()
        .toList();
    final buds = (_budgets[uid]?.values ?? const [])
        .where((b) => (b.updatedAt as int) > sinceMs)
        .cast<dynamic>()
        .toList();
    final goals = (_goals[uid]?.values ?? const [])
        .where((g) => (g.updatedAt as int) > sinceMs)
        .cast<dynamic>()
        .toList();
    final recs = (_recurringRules[uid]?.values ?? const [])
        .where((r) => (r.updatedAt as int) > sinceMs)
        .cast<dynamic>()
        .toList();

    return SyncBundle(
      categories: cats.cast(),
      transactions: txs.cast(),
      budgets: buds.cast(),
      goals: goals.cast(),
      recurringRules: recs.cast(),
    );
  }

  @override
  Future<UserProfile?> pullUserProfile(String uid) async => users[uid];

  @override
  Future<void> pushUserProfile(UserProfile user) async {
    users[user.uid] = user;
  }
}
