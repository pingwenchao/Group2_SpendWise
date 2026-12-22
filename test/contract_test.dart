import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/models/budget_item.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/transaction_item.dart';

void main() {
  test('Default 7 categories (including Other) use deterministic UUID v5 IDs', () {
    final first = CategoryItem.defaultCategoriesForUser('uid_1');
    final second = CategoryItem.defaultCategoriesForUser('uid_1');

    expect(first.length, 7);
    expect(first.any((c) => c.name == 'Other'), isTrue);
    for (var i = 0; i < first.length; i++) {
      expect(first[i].id, second[i].id);
      expect(first[i].isCustom, isFalse);
      expect(first[i].colorValue, isNonZero);
    }
    expect(first.map((c) => c.colorValue).toSet().length, 7);
  });

  test('Multi-account isolation strictly separates uid_a and uid_b records',
      () async {
    final repo = FakeSpendWiseRepository();
    await repo.seedDefaultCategories('uid_a');
    await repo.seedDefaultCategories('uid_b');

    final catsA = await repo.getCategories('uid_a');
    final catsB = await repo.getCategories('uid_b');

    await repo.upsertTransaction(
      TransactionItem(
        id: 'tx_a1',
        uid: 'uid_a',
        type: TransactionType.expense,
        amount: 14.50,
        categoryId: catsA.first.id,
        date: DateTime(2026, 12, 22),
        note: 'Nasi lemak',
        updatedAt: 0,
      ),
    );

    final listA = await repo.getTransactions('uid_a');
    final listB = await repo.getTransactions('uid_b');

    expect(listA.length, 1);
    expect(listB, isEmpty);
    expect(catsA.first.id, isNot(catsB.first.id));
  });

  test(
      'Deleting custom category reassigns transactions to Other and soft-deletes linked budgets',
      () async {
    final repo = FakeSpendWiseRepository();
    const uid = 'uid_test';
    await repo.seedDefaultCategories(uid);

    final customCat = CategoryItem(
      id: 'cat_coffee',
      uid: uid,
      name: 'Coffee',
      iconCode: CategoryIconCatalog.coffee,
      colorValue: CategoryColorPalette.amber,
      isCustom: true,
      updatedAt: 0,
    );
    await repo.upsertCategory(customCat);

    await repo.upsertTransaction(
      TransactionItem(
        id: 'tx_coffee',
        uid: uid,
        type: TransactionType.expense,
        amount: 9.90,
        categoryId: customCat.id,
        date: DateTime(2026, 12, 22),
        note: 'Iced latte',
        updatedAt: 0,
      ),
    );

    await repo.upsertBudget(
      const BudgetItem(
        id: 'bud_coffee',
        uid: uid,
        categoryId: 'cat_coffee',
        month: '2026-12',
        limitAmount: 100.0,
        updatedAt: 0,
      ),
    );

    await repo.deleteCustomCategory(uid: uid, categoryId: customCat.id);

    final txs = await repo.getTransactions(uid);
    final budgets = await repo.getBudgets(uid, month: '2026-12');
    final cats = await repo.getCategories(uid);

    expect(cats.any((c) => c.id == customCat.id), isFalse);
    expect(txs.single.categoryId, CategoryItem.otherCategoryIdFor(uid));
    expect(budgets, isEmpty);
  });

  test('Nullable BudgetItem.categoryId separates overall and category budgets',
      () async {
    final repo = FakeSpendWiseRepository();
    const uid = 'uid_budget';
    await repo.seedDefaultCategories(uid);
    final foodId = CategoryItem.defaultIdFor(uid, 'food');

    await repo.upsertBudget(
      const BudgetItem(
        id: 'b_overall',
        uid: uid,
        categoryId: null,
        month: '2026-12',
        limitAmount: 800,
        updatedAt: 0,
      ),
    );
    await repo.upsertBudget(
      BudgetItem(
        id: 'b_food',
        uid: uid,
        categoryId: foodId,
        month: '2026-12',
        limitAmount: 300,
        updatedAt: 0,
      ),
    );
    // Upserting another overall budget updates existing instead of duplicating.
    await repo.upsertBudget(
      const BudgetItem(
        id: 'b_overall_new',
        uid: uid,
        categoryId: null,
        month: '2026-12',
        limitAmount: 950,
        updatedAt: 0,
      ),
    );

    final budgets = await repo.getBudgets(uid, month: '2026-12');
    expect(budgets.length, 2);
    expect(budgets.first.isOverall, isTrue);
    expect(budgets.first.limitAmount, 950);
    expect(budgets.last.categoryId, foodId);
  });

  test('TransactionItem serializes optional receiptThumbBase64 cleanly', () {
    final tx = TransactionItem(
      id: 'tx_receipt',
      uid: 'uid_r',
      type: TransactionType.expense,
      amount: 25.00,
      categoryId: 'cat_food',
      date: DateTime(2026, 12, 22),
      note: 'Bookshop receipt',
      receiptFile: 'receipt_001.jpg',
      receiptThumbBase64: 'AAAABBBB',
      updatedAt: 42,
    );

    expect(tx.hasReceipt, isTrue);
    final withoutThumb = tx.toFirestoreMap(includeThumbnail: false);
    final withThumb = tx.toFirestoreMap(includeThumbnail: true);

    expect(withoutThumb['receiptThumbBase64'], isNull);
    expect(withThumb['receiptThumbBase64'], 'AAAABBBB');
    expect(TransactionItem.fromMap(tx.toMap()).receiptThumbBase64, 'AAAABBBB');
  });

  testWidgets('SpendWiseApp foundation boots cleanly on narrow screens',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const SpendWiseApp(firebaseReady: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('SpendWise'), findsOneWidget);
    expect(find.text('Team Feature Modules'), findsOneWidget);
    expect(find.text('Local Offline Preview Mode'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
