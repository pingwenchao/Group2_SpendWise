import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/recurring_rule.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';
import '../repositories/spendwise_repository.dart';
import 'cloud_sync_backend.dart';

/// Cloud Firestore implementation of [CloudSyncBackend] aligned with
/// SpendWise Firestore Security Rules v2 (`users/{uid}` and 4 subcollections).
///
/// Enforces network timeouts and per-document error isolation so a single
/// malformed document or stalled captive portal never hangs or crashes sync.
class FirestoreCloudSyncBackend implements CloudSyncBackend {
  static const int maxOpsPerBatch = 450;
  static const Duration networkTimeout = Duration(seconds: 25);

  static const String _usersCollection = 'users';
  static const String _categoriesSubcollection = 'categories';
  static const String _transactionsSubcollection = 'transactions';
  static const String _budgetsSubcollection = 'budgets';
  static const String _goalsSubcollection = 'savings_goals';
  static const String _recurringSubcollection = 'recurring_rules';

  final FirebaseFirestore _firestore;

  FirestoreCloudSyncBackend({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  bool get isFirebaseBacked => true;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection(_usersCollection).doc(uid);

  @override
  Future<void> pushChanges({
    required UserProfile user,
    required SyncBundle bundle,
    bool includeThumbnails = false,
  }) async {
    final userRef = _userDoc(user.uid);
    final categoriesRef = userRef.collection(_categoriesSubcollection);
    final transactionsRef = userRef.collection(_transactionsSubcollection);
    final budgetsRef = userRef.collection(_budgetsSubcollection);
    final goalsRef = userRef.collection(_goalsSubcollection);
    final recurringRef = userRef.collection(_recurringSubcollection);

    WriteBatch batch = _firestore.batch();
    int pendingOps = 0;

    Future<void> addWrite(
      DocumentReference<Map<String, dynamic>> ref,
      Map<String, dynamic> data,
    ) async {
      batch.set(ref, data, SetOptions(merge: true));
      pendingOps++;
      if (pendingOps >= maxOpsPerBatch) {
        await batch.commit().timeout(networkTimeout);
        batch = _firestore.batch();
        pendingOps = 0;
      }
    }

    await addWrite(userRef, user.toFirestoreMap());

    for (final category in bundle.categories) {
      if (category.uid != user.uid) continue;
      await addWrite(categoriesRef.doc(category.id), category.toFirestoreMap());
    }

    for (final tx in bundle.transactions) {
      if (tx.uid != user.uid) continue;
      await addWrite(
        transactionsRef.doc(tx.id),
        tx.toFirestoreMap(includeThumbnail: includeThumbnails),
      );
    }

    for (final budget in bundle.budgets) {
      if (budget.uid != user.uid) continue;
      await addWrite(budgetsRef.doc(budget.id), budget.toFirestoreMap());
    }

    for (final goal in bundle.goals) {
      if (goal.uid != user.uid) continue;
      await addWrite(goalsRef.doc(goal.id), goal.toFirestoreMap());
    }

    for (final rule in bundle.recurringRules) {
      if (rule.uid != user.uid) continue;
      await addWrite(recurringRef.doc(rule.id), rule.toFirestoreMap());
    }

    if (pendingOps > 0) {
      await batch.commit().timeout(networkTimeout);
    }
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _fetchSubcollection(
    CollectionReference<Map<String, dynamic>> col,
    int sinceMs,
  ) {
    const serverOnly = GetOptions(source: Source.server);
    final query =
        sinceMs > 0 ? col.where('updatedAt', isGreaterThan: sinceMs) : col;
    return query.get(serverOnly).timeout(networkTimeout);
  }

  @override
  Future<SyncBundle> pullChanges({
    required String uid,
    required int sinceMs,
  }) async {
    final userRef = _userDoc(uid);

    final snapshots = await Future.wait([
      _fetchSubcollection(userRef.collection(_categoriesSubcollection), sinceMs),
      _fetchSubcollection(userRef.collection(_transactionsSubcollection), sinceMs),
      _fetchSubcollection(userRef.collection(_budgetsSubcollection), sinceMs),
      _fetchSubcollection(userRef.collection(_goalsSubcollection), sinceMs),
      _fetchSubcollection(userRef.collection(_recurringSubcollection), sinceMs),
    ]);

    List<T> parseDocs<T>(
      QuerySnapshot<Map<String, dynamic>> snapshot,
      String label,
      T Function(Map<String, dynamic> data) parser,
    ) {
      final results = <T>[];
      for (final doc in snapshot.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          data.putIfAbsent('id', () => doc.id);
          data.putIfAbsent('uid', () => uid);
          results.add(parser(data));
        } catch (e) {
          debugPrint('SpendWise skipped malformed $label doc ${doc.id}: $e');
        }
      }
      return results;
    }

    return SyncBundle(
      categories: parseDocs(snapshots[0], 'category', CategoryItem.fromMap),
      transactions: parseDocs(snapshots[1], 'transaction', TransactionItem.fromMap),
      budgets: parseDocs(snapshots[2], 'budget', BudgetItem.fromMap),
      goals: parseDocs(snapshots[3], 'savings_goal', SavingsGoal.fromMap),
      recurringRules:
          parseDocs(snapshots[4], 'recurring_rule', RecurringRule.fromMap),
    );
  }

  @override
  Future<UserProfile?> pullUserProfile(String uid) async {
    final snapshot = await _userDoc(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    final raw = snapshot.data();
    if (!snapshot.exists || raw == null) return null;
    final data = Map<String, dynamic>.from(raw);
    data['uid'] = uid;
    return UserProfile.fromMap(data);
  }

  @override
  Future<void> pushUserProfile(UserProfile user) async {
    await _userDoc(user.uid)
        .set(user.toFirestoreMap(), SetOptions(merge: true))
        .timeout(networkTimeout);
  }
}
