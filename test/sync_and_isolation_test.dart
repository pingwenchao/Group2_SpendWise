import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/data/remote/cloud_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/models/budget_item.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/savings_goal.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';

/// Shared deterministic logical clock for simulated multi-device sync tests.
/// Prevents wall-clock races when two [FakeSpendWiseRepository] instances
/// perform mutations within the same millisecond on fast CI runners.
class _SharedLogicalClock {
  int _current = 1000;

  int tick() => ++_current;
}

class _ClockedFakeRepository extends FakeSpendWiseRepository {
  final _SharedLogicalClock _sharedClock;

  _ClockedFakeRepository(this._sharedClock);

  @override
  int nextTimestamp() => _sharedClock.tick();
}

/// Simulates the Pro incremental push/pull/merge cycle on one device,
/// advancing the device's sync cursor strictly via `maxUpdatedAt` (never
/// `DateTime.now()`).
Future<int> _syncDevice({
  required FakeSpendWiseRepository repo,
  required FakeCloudSyncBackend cloud,
  required UserProfile user,
  required int lastSyncedAt,
  required bool includeThumbnails,
}) async {
  final localDelta = await repo.getModifiedSince(
    uid: user.uid,
    sinceMs: lastSyncedAt,
  );
  await cloud.pushChanges(
    user: user,
    bundle: localDelta,
    includeThumbnails: includeThumbnails,
  );
  await repo.markSynced(uid: user.uid, bundle: localDelta);

  final remoteDelta = await cloud.pullChanges(
    uid: user.uid,
    sinceMs: lastSyncedAt,
  );
  await repo.mergeRemoteChanges(uid: user.uid, bundle: remoteDelta);

  int nextCursor = lastSyncedAt;
  nextCursor = localDelta.maxUpdatedAt(nextCursor);
  nextCursor = remoteDelta.maxUpdatedAt(nextCursor);
  return nextCursor;
}

void main() {
  group('Two-device Pro Cloud Sync & Soft-Delete Tombstones', () {
    test(
        'propagates create, update, and soft-delete tombstones across two devices without resurrection',
        () async {
      const uid = 'uid_student_pro';
      const user = UserProfile(
        uid: uid,
        name: 'Pan Ziheng',
        email: '226922@student.upm.edu.my',
        planTier: PlanTier.pro,
        syncReceiptThumbnails: false,
        updatedAt: 1,
      );

      final clock = _SharedLogicalClock();
      final deviceA = _ClockedFakeRepository(clock);
      final deviceB = _ClockedFakeRepository(clock);
      final cloud = FakeCloudSyncBackend();

      int cursorA = 0;
      int cursorB = 0;

      // 1. Device A creates default categories, custom category, transaction,
      //    overall budget, category budget, and savings goal.
      await deviceA.seedDefaultCategories(uid);
      final foodId = CategoryItem.defaultIdFor(uid, 'food');

      await deviceA.upsertCategory(
        const CategoryItem(
          id: 'cat_printing',
          uid: uid,
          name: 'Printing',
          iconCode: CategoryIconCatalog.study,
          colorValue: CategoryColorPalette.indigo,
          isCustom: true,
          updatedAt: 0,
        ),
      );

      await deviceA.upsertTransaction(
        TransactionItem(
          id: 'tx_1',
          uid: uid,
          type: TransactionType.expense,
          amount: 12.50,
          categoryId: foodId,
          date: DateTime(2026, 12, 20),
          note: 'Nasi lemak + teh ais',
          receiptFile: 'receipt_100.jpg',
          receiptThumbBase64: 'VEVTVF9USFVNQg==',
          updatedAt: 0,
        ),
      );

      await deviceA.upsertTransaction(
        TransactionItem(
          id: 'tx_2',
          uid: uid,
          type: TransactionType.expense,
          amount: 8.00,
          categoryId: 'cat_printing',
          date: DateTime(2026, 12, 21),
          note: 'Lab handout printing',
          updatedAt: 0,
        ),
      );

      await deviceA.upsertBudget(
        const BudgetItem(
          id: 'bud_overall',
          uid: uid,
          categoryId: null,
          month: '2026-12',
          limitAmount: 900,
          updatedAt: 0,
        ),
      );

      await deviceA.upsertBudget(
        const BudgetItem(
          id: 'bud_printing',
          uid: uid,
          categoryId: 'cat_printing',
          month: '2026-12',
          limitAmount: 50,
          updatedAt: 0,
        ),
      );

      await deviceA.upsertSavingsGoal(
        SavingsGoal(
          id: 'goal_laptop',
          uid: uid,
          title: 'Final Year Laptop Fund',
          targetAmount: 2500,
          currentAmount: 600,
          deadline: DateTime(2027, 6, 1),
          updatedAt: 0,
        ),
      );

      // Sync Device A -> Cloud -> Device B (thumbnails OFF by default).
      cursorA = await _syncDevice(
        repo: deviceA,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorA,
        includeThumbnails: false,
      );
      cursorB = await _syncDevice(
        repo: deviceB,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorB,
        includeThumbnails: false,
      );

      final deviceBTxsInitial = await deviceB.getTransactions(uid);
      expect(deviceBTxsInitial.length, 2);
      expect((await deviceB.getBudgets(uid, month: '2026-12')).length, 2);
      expect((await deviceB.getSavingsGoals(uid)).single.title,
          'Final Year Laptop Fund');

      // 2. Device B edits tx_1 amount & note and pushes back to Device A.
      final tx1OnB =
          deviceBTxsInitial.firstWhere((TransactionItem t) => t.id == 'tx_1');
      await deviceB.upsertTransaction(
        tx1OnB.copyWith(amount: 15.00, note: 'Nasi lemak + teh ais + kuih'),
      );

      cursorB = await _syncDevice(
        repo: deviceB,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorB,
        includeThumbnails: false,
      );
      cursorA = await _syncDevice(
        repo: deviceA,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorA,
        includeThumbnails: false,
      );

      final updatedTx1OnA = (await deviceA.getTransactions(uid))
          .firstWhere((TransactionItem t) => t.id == 'tx_1');
      expect(updatedTx1OnA.amount, 15.00);
      expect(updatedTx1OnA.note, 'Nasi lemak + teh ais + kuih');

      // 3. Device A deletes tx_1 AND deletes custom category `cat_printing`
      //    (which reassigns tx_2 to Other and soft-deletes bud_printing).
      await deviceA.deleteTransaction(uid: uid, transactionId: 'tx_1');
      await deviceA.deleteCustomCategory(
        uid: uid,
        categoryId: 'cat_printing',
      );

      cursorA = await _syncDevice(
        repo: deviceA,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorA,
        includeThumbnails: false,
      );
      cursorB = await _syncDevice(
        repo: deviceB,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorB,
        includeThumbnails: false,
      );

      // Verify tombstones propagated cleanly to Device B.
      final deviceBTxsAfterDelete = await deviceB.getTransactions(uid);
      expect(deviceBTxsAfterDelete.map((t) => t.id), ['tx_2']);
      expect(
        deviceBTxsAfterDelete.single.categoryId,
        CategoryItem.otherCategoryIdFor(uid),
      );
      final deviceBBudgetsAfterDelete =
          await deviceB.getBudgets(uid, month: '2026-12');
      expect(deviceBBudgetsAfterDelete.map((b) => b.id), ['bud_overall']);
      expect(
        (await deviceB.getCategories(uid)).any((c) => c.id == 'cat_printing'),
        isFalse,
      );

      // 4. Subsequent sync cycles must NOT resurrect deleted tx_1.
      cursorB = await _syncDevice(
        repo: deviceB,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorB,
        includeThumbnails: false,
      );
      cursorA = await _syncDevice(
        repo: deviceA,
        cloud: cloud,
        user: user,
        lastSyncedAt: cursorA,
        includeThumbnails: false,
      );

      expect((await deviceA.getTransactions(uid)).map((t) => t.id), ['tx_2']);
      expect((await deviceB.getTransactions(uid)).map((t) => t.id), ['tx_2']);
    });

    test('includeThumbnails toggle controls whether Base64 thumbnails sync',
        () async {
      const uid = 'uid_thumb_toggle';
      const userThumbOff = UserProfile(
        uid: uid,
        name: 'Privacy Student',
        email: 'privacy@student.upm.edu.my',
        planTier: PlanTier.pro,
        syncReceiptThumbnails: false,
        updatedAt: 1,
      );

      final clock = _SharedLogicalClock();
      final deviceA = _ClockedFakeRepository(clock);
      final deviceB = _ClockedFakeRepository(clock);
      final cloud = FakeCloudSyncBackend();

      await deviceA.seedDefaultCategories(uid);
      final foodId = CategoryItem.defaultIdFor(uid, 'food');

      await deviceA.upsertTransaction(
        TransactionItem(
          id: 'tx_private',
          uid: uid,
          type: TransactionType.expense,
          amount: 19.90,
          categoryId: foodId,
          date: DateTime(2026, 12, 22),
          note: 'Private receipt',
          receiptFile: 'receipt_private.jpg',
          receiptThumbBase64: 'U0VDUkVUX1RIVU1C',
          updatedAt: 0,
        ),
      );

      // Sync with includeThumbnails: false -> filename syncs, Base64 stripped.
      int cursorA = await _syncDevice(
        repo: deviceA,
        cloud: cloud,
        user: userThumbOff,
        lastSyncedAt: 0,
        includeThumbnails: false,
      );
      int cursorB = await _syncDevice(
        repo: deviceB,
        cloud: cloud,
        user: userThumbOff,
        lastSyncedAt: 0,
        includeThumbnails: false,
      );

      final txOnBWithoutThumb = (await deviceB.getTransactions(uid)).single;
      expect(txOnBWithoutThumb.receiptFile, 'receipt_private.jpg');
      expect(txOnBWithoutThumb.receiptThumbBase64, isNull);

      // Enable thumbnail sync and add a second transaction with thumbnail.
      final userThumbOn = userThumbOff.copyWith(syncReceiptThumbnails: true);
      await deviceA.upsertTransaction(
        TransactionItem(
          id: 'tx_shared_thumb',
          uid: uid,
          type: TransactionType.expense,
          amount: 34.00,
          categoryId: foodId,
          date: DateTime(2026, 12, 22),
          note: 'Club claim receipt',
          receiptFile: 'receipt_claim.jpg',
          receiptThumbBase64: 'Q0xVQl9USFVNQl9CQVNFNjQ=',
          updatedAt: 0,
        ),
      );

      cursorA = await _syncDevice(
        repo: deviceA,
        cloud: cloud,
        user: userThumbOn,
        lastSyncedAt: cursorA,
        includeThumbnails: true,
      );
      cursorB = await _syncDevice(
        repo: deviceB,
        cloud: cloud,
        user: userThumbOn,
        lastSyncedAt: cursorB,
        includeThumbnails: true,
      );

      final txOnBWithThumb = (await deviceB.getTransactions(uid))
          .firstWhere((t) => t.id == 'tx_shared_thumb');
      expect(txOnBWithThumb.receiptFile, 'receipt_claim.jpg');
      expect(txOnBWithThumb.receiptThumbBase64, 'Q0xVQl9USFVNQl9CQVNFNjQ=');
      expect(cursorA, greaterThan(0));
      expect(cursorB, greaterThan(0));
    });
  });

  group('Multi-Account Isolation Across Cloud Sync', () {
    test('strictly isolates records and thumbnails between uid_alpha and uid_beta',
        () async {
      const userAlpha = UserProfile(
        uid: 'uid_alpha',
        name: 'Student Alpha',
        email: 'alpha@student.upm.edu.my',
        planTier: PlanTier.pro,
        syncReceiptThumbnails: true,
        updatedAt: 1,
      );
      const userBeta = UserProfile(
        uid: 'uid_beta',
        name: 'Student Beta',
        email: 'beta@student.upm.edu.my',
        planTier: PlanTier.pro,
        syncReceiptThumbnails: true,
        updatedAt: 1,
      );

      final clock = _SharedLogicalClock();
      final sharedDeviceRepo = _ClockedFakeRepository(clock);
      final betaSecondDeviceRepo = _ClockedFakeRepository(clock);
      final sharedCloud = FakeCloudSyncBackend();

      await sharedDeviceRepo.seedDefaultCategories(userAlpha.uid);
      await sharedDeviceRepo.seedDefaultCategories(userBeta.uid);

      await sharedDeviceRepo.upsertTransaction(
        TransactionItem(
          id: 'tx_alpha_1',
          uid: userAlpha.uid,
          type: TransactionType.expense,
          amount: 42.00,
          categoryId: CategoryItem.defaultIdFor(userAlpha.uid, 'food'),
          date: DateTime(2026, 12, 22),
          note: 'Alpha private expense',
          receiptFile: 'alpha.jpg',
          receiptThumbBase64: 'QUxQSEFfVEhVTUI=',
          updatedAt: 0,
        ),
      );

      await sharedDeviceRepo.upsertTransaction(
        TransactionItem(
          id: 'tx_beta_1',
          uid: userBeta.uid,
          type: TransactionType.income,
          amount: 800.00,
          categoryId: CategoryItem.defaultIdFor(userBeta.uid, 'allowance'),
          date: DateTime(2026, 12, 22),
          note: 'Beta allowance',
          updatedAt: 0,
        ),
      );

      await _syncDevice(
        repo: sharedDeviceRepo,
        cloud: sharedCloud,
        user: userAlpha,
        lastSyncedAt: 0,
        includeThumbnails: true,
      );
      await _syncDevice(
        repo: sharedDeviceRepo,
        cloud: sharedCloud,
        user: userBeta,
        lastSyncedAt: 0,
        includeThumbnails: true,
      );

      // Beta pulls onto a fresh second device: must see only Beta's data.
      await _syncDevice(
        repo: betaSecondDeviceRepo,
        cloud: sharedCloud,
        user: userBeta,
        lastSyncedAt: 0,
        includeThumbnails: true,
      );

      final betaTxs = await betaSecondDeviceRepo.getTransactions(userBeta.uid);
      final alphaTxsOnBetaRepo =
          await betaSecondDeviceRepo.getTransactions(userAlpha.uid);

      expect(betaTxs.map((t) => t.id), ['tx_beta_1']);
      expect(alphaTxsOnBetaRepo, isEmpty);

      // Even if a malformed cross-UID bundle is passed to mergeRemoteChanges,
      // repository isolation ignores records belonging to another UID.
      final alphaBundle = await sharedCloud.pullChanges(
        uid: userAlpha.uid,
        sinceMs: 0,
      );
      await betaSecondDeviceRepo.mergeRemoteChanges(
        uid: userBeta.uid,
        bundle: alphaBundle,
      );

      final betaTxsAfterCrossMerge =
          await betaSecondDeviceRepo.getTransactions(userBeta.uid);
      expect(betaTxsAfterCrossMerge.map((t) => t.id), ['tx_beta_1']);
    });
  });
}
