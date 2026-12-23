import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';
import '../repositories/spendwise_repository.dart';
import 'cloud_sync_backend.dart';

/// Cloud Firestore implementation of [CloudSyncBackend] aligned with
/// SpendWise Firestore Security Rules v2 (`users/{uid}` and 4 subcollections).
class FirestoreCloudSyncBackend implements CloudSyncBackend {
  static const int maxOpsPerBatch = 450;

  static const String _usersCollection = 'users';
  static const String _categoriesSubcollection = 'categories';
  static const String _transactionsSubcollection = 'transactions';
  static const String _budgetsSubcollection = 'budgets';
  static const String _goalsSubcollection = 'savings_goals';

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

    WriteBatch batch = _firestore.batch();
    int pendingOps = 0;

    Future<void> addWrite(
      DocumentReference<Map<String, dynamic>> ref,
      Map<String, dynamic> data,
    ) async {
      batch.set(ref, data, SetOptions(merge: true));
      pendingOps++;
      if (pendingOps >= maxOpsPerBatch) {
        await batch.commit();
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

    if (pendingOps > 0) {
      await batch.commit();
    }
  }

  @override
  Future<SyncBundle> pullChanges({
    required String uid,
    required int sinceMs,
  }) async {
    final userRef = _userDoc(uid);

    final snapshots = await Future.wait([
      userRef
          .collection(_categoriesSubcollection)
          .where('updatedAt', isGreaterThan: sinceMs)
          .get(),
      userRef
          .collection(_transactionsSubcollection)
          .where('updatedAt', isGreaterThan: sinceMs)
          .get(),
      userRef
          .collection(_budgetsSubcollection)
          .where('updatedAt', isGreaterThan: sinceMs)
          .get(),
      userRef
          .collection(_goalsSubcollection)
          .where('updatedAt', isGreaterThan: sinceMs)
          .get(),
    ]);

    final categories = snapshots[0].docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data.putIfAbsent('id', () => doc.id);
      data.putIfAbsent('uid', () => uid);
      return CategoryItem.fromMap(data);
    }).toList();

    final transactions = snapshots[1].docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data.putIfAbsent('id', () => doc.id);
      data.putIfAbsent('uid', () => uid);
      return TransactionItem.fromMap(data);
    }).toList();

    final budgets = snapshots[2].docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data.putIfAbsent('id', () => doc.id);
      data.putIfAbsent('uid', () => uid);
      return BudgetItem.fromMap(data);
    }).toList();

    final goals = snapshots[3].docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      data.putIfAbsent('id', () => doc.id);
      data.putIfAbsent('uid', () => uid);
      return SavingsGoal.fromMap(data);
    }).toList();

    return SyncBundle(
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      goals: goals,
    );
  }

  @override
  Future<UserProfile?> pullUserProfile(String uid) async {
    final snapshot = await _userDoc(uid).get();
    final raw = snapshot.data();
    if (!snapshot.exists || raw == null) return null;
    final data = Map<String, dynamic>.from(raw);
    data['uid'] = uid;
    return UserProfile.fromMap(data);
  }
}
