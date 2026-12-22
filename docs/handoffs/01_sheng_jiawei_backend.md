# SpendWise v2 开发交接说明书 — 01 Data / Backend

## 1. 任务基本信息与硬红线
- **负责人：** SHENG JIAWEI（Matric: `226994` · GitHub: `@226994-oss` · Email: `226994@student.upm.edu.my`）
- **关联 Issue：** https://github.com/pingwenchao/Group2_SpendWise/issues/3
- **目标分支：** `feat/backend-data-sync`
- **Firebase 项目：** `group2-spendwise-app`（Android 包名 `com.upm.ssw3401.group2.spendwise`；如需联云调试，私聊组长获取 `android/app/google-services.json`）

### 允许新建 / 修改的文件（零跨分支冲突）
- `lib/data/local/app_database.dart`
- `lib/data/local/prefs_service.dart`
- `lib/data/repositories/sqlite_spendwise_repository.dart`
- `lib/data/remote/firebase_auth_service.dart`
- `lib/data/remote/firestore_cloud_sync_backend.dart`
- `lib/viewmodels/auth_viewmodel.dart`
- `lib/viewmodels/sync_viewmodel.dart`

### 严禁修改的冻结文件
- `lib/models/*`、`lib/data/repositories/spendwise_repository.dart`、`lib/data/repositories/fake_spendwise_repository.dart`、`lib/data/remote/auth_service.dart`、`lib/data/remote/cloud_sync_backend.dart`
- `pubspec.yaml`、`android/*`、`.github/*`、`lib/main.dart`、`lib/app.dart`
- **绝不提交** `android/app/google-services.json` 或任何密钥文件。

---

## 2. `main` 现有冻结契约速查
- `UserProfile`: `uid`, `name`, `email`, `planTier` (`PlanTier.free/pro`), `emailVerified` (`bool`), `syncReceiptThumbnails` (`bool`), `updatedAt` (`int`). 提供 `toMap()`（SQLite `0/1`）与 `toFirestoreMap()`（Firestore `bool`）。
- `CategoryItem`: `id` (UUID), `uid`, `name`, `iconCode`, `colorValue`, `isCustom`, `updatedAt`, `isDeleted`. 提供 `CategoryItem.defaultCategoriesForUser(uid, {updatedAt})` 与 `CategoryItem.otherCategoryIdFor(uid)`。
- `TransactionItem`: `id` (UUID), `uid`, `type` (`expense/income`), `amount`, `categoryId`, `date` (ms), `note`, `receiptFile?`, `receiptThumbBase64?`, `updatedAt`, `isDeleted`. 提供 `toMap()` 与 `toFirestoreMap({required bool includeThumbnail})`。
- `BudgetItem`: `id` (UUID), `uid`, `categoryId?`（`null` 表示月度总预算）, `month` (`YYYY-MM`), `limitAmount`, `updatedAt`, `isDeleted`.
- `SavingsGoal`: `id` (UUID), `uid`, `title`, `targetAmount`, `currentAmount`, `deadline` (ms), `updatedAt`, `isDeleted`.
- `SpendWiseRepository`: 抽象接口含 User / Category / Transaction / Budget / SavingsGoal CRUD + `getModifiedSince` + `mergeRemoteChanges`。
- `AuthService`: 抽象接口含 `isFirebaseBacked`, `authStateChanges`, `currentUser`, `register`, `signIn`, `signOut`, `sendPasswordResetEmail`, `updateDisplayName`, `sendEmailVerification`, `reloadUser`。
- `CloudSyncBackend`: 抽象接口含 `isFirebaseBacked`, `pushChanges({required UserProfile user, required SyncBundle bundle, bool includeThumbnails = false})`, `pullChanges({required String uid, required int sinceMs})`。

---

## 3. 逐文件详细技术规格与公开 API

### 3.1 `lib/data/local/app_database.dart`
封装 `sqflite` 单例，数据库名 `spendwise.db`，版本 `1`。创建 5 张表和 4 个索引：

```sql
CREATE TABLE users (
  uid TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  planTier TEXT NOT NULL DEFAULT 'free',
  emailVerified INTEGER NOT NULL DEFAULT 0,
  syncReceiptThumbnails INTEGER NOT NULL DEFAULT 0,
  updatedAt INTEGER NOT NULL
);

CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  uid TEXT NOT NULL,
  name TEXT NOT NULL,
  iconCode INTEGER NOT NULL,
  colorValue INTEGER NOT NULL,
  isCustom INTEGER NOT NULL DEFAULT 0,
  updatedAt INTEGER NOT NULL,
  isDeleted INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE transactions (
  id TEXT PRIMARY KEY,
  uid TEXT NOT NULL,
  type TEXT NOT NULL,
  amount REAL NOT NULL,
  categoryId TEXT NOT NULL,
  date INTEGER NOT NULL,
  note TEXT NOT NULL DEFAULT '',
  receiptFile TEXT,
  receiptThumbBase64 TEXT,
  updatedAt INTEGER NOT NULL,
  isDeleted INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE budgets (
  id TEXT PRIMARY KEY,
  uid TEXT NOT NULL,
  categoryId TEXT,
  month TEXT NOT NULL,
  limitAmount REAL NOT NULL,
  updatedAt INTEGER NOT NULL,
  isDeleted INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE savings_goals (
  id TEXT PRIMARY KEY,
  uid TEXT NOT NULL,
  title TEXT NOT NULL,
  targetAmount REAL NOT NULL,
  currentAmount REAL NOT NULL DEFAULT 0,
  deadline INTEGER NOT NULL,
  updatedAt INTEGER NOT NULL,
  isDeleted INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX idx_cat_uid_sync ON categories (uid, isDeleted, updatedAt);
CREATE INDEX idx_tx_uid_date ON transactions (uid, isDeleted, date DESC);
CREATE INDEX idx_bud_uid_month ON budgets (uid, isDeleted, month);
CREATE INDEX idx_goal_uid_sync ON savings_goals (uid, isDeleted, updatedAt);
```
提供方法：`Future<Database> get database` 与 `Future<void> close()`。

### 3.2 `lib/data/local/prefs_service.dart`
封装 `shared_preferences`，按 `uid` 隔离同步游标：
- Keys：`dark_mode`（`bool`）、`last_synced_<uid>`（`int`）
- 方法：
  - `Future<bool> isDarkMode()`
  - `Future<void> setDarkMode(bool value)`
  - `Future<int> getLastSyncedAt(String uid)`
  - `Future<void> setLastSyncedAt(String uid, int timestampMs)`

### 3.3 `lib/data/repositories/sqlite_spendwise_repository.dart`
实现 `SpendWiseRepository`（构造函数 `SqliteSpendWiseRepository({AppDatabase? db})`）：
- 维护内部单调时间戳 helper `_nextTimestamp()`（`now > _lastTs ? now : _lastTs + 1`），确保连续操作严格递增。
- **所有活跃读取必须带 `WHERE uid = ? AND isDeleted = 0`**，绝不跨账号泄露数据。
- `seedDefaultCategories(uid)`：检查是否已存在 `uid = ? AND isCustom = 0`；没有则批量 `ConflictAlgorithm.ignore` 插入 `CategoryItem.defaultCategoriesForUser(uid, updatedAt: ts)`（共 7 个，含 `Other`）。
- `deleteCustomCategory(uid, categoryId)`：必须在 **`db.transaction((txn) async { ... })`** 内原子执行 3 步：
  1. 校验该分类属于 `uid` 且 `isCustom == 1`；
  2. 将该分类 `isDeleted = 1, updatedAt = ts`；
  3. 将关联 `transactions` 改到 `CategoryItem.otherCategoryIdFor(uid)`（同步更新 `updatedAt = ts`）；
  4. 将关联 `budgets` 软删除（`isDeleted = 1, updatedAt = ts`），**不要**把预算改成 `Other`（防止冲突）。
- `upsertBudget(budget)`：插入前查活跃重复项：
  - 若 `budget.categoryId == null`：`WHERE uid = ? AND month = ? AND categoryId IS NULL AND isDeleted = 0`；
  - 否则：`WHERE uid = ? AND month = ? AND categoryId = ? AND isDeleted = 0`；
  - 若已存在且 `id` 不同，直接更新旧行 `limitAmount` 和 `updatedAt`，防止出现两条总预算。
- `getModifiedSince(uid, sinceMs)`：**不要过滤 `isDeleted = 0`**！必须返回 `uid = ? AND updatedAt > ?` 的全部记录（包括软删除墓碑），否则删掉的账单无法同步到云端。
- `mergeRemoteChanges(uid, bundle)`：在 `db.transaction` 内逐表执行 Last-Write-Wins（仅当本地不存在或 `remote.updatedAt >= local.updatedAt` 时覆盖写入；忽略 `uid` 不匹配的脏数据）。

### 3.4 `lib/data/remote/firebase_auth_service.dart`
实现 `AuthService`（对齐老师 Week 9 `AuthPage` 完整生命周期）：
- 监听 `_auth.userChanges()`（不要只用 `authStateChanges()`，因为 `updateDisplayName` 和 `reload` 后 `userChanges()` 才会立刻刷新 UI）。
- `isFirebaseBacked => true`。
- `register`：`createUserWithEmailAndPassword` → `updateDisplayName(name)` → `reload()` → 返回 `AuthSessionUser`。
- `signIn`：`signInWithEmailAndPassword` → 返回 `AuthSessionUser`。
- `signOut`：`_auth.signOut()`。
- `sendPasswordResetEmail(email)`。
- `updateDisplayName(name)`：调用 `user.updateDisplayName` + `reload()`。
- `sendEmailVerification()`：调用 `user.sendEmailVerification()`。
- `reloadUser()`：调用 `user.reload()` 并返回最新 `_auth.currentUser`。
- 静态方法 `static String friendlyAuthError(FirebaseAuthException e)` 覆盖 9 类错误码：
  `invalid-email`, `user-not-found`, `wrong-password`, `invalid-credential`, `email-already-in-use`, `weak-password`, `operation-not-allowed`, `too-many-requests`, `network-request-failed`（加 `default`）。

### 3.5 `lib/data/remote/firestore_cloud_sync_backend.dart`
实现 `CloudSyncBackend`（路径与已发布 Rules v2 严格对齐）：
- 用户档案文档：`users/{uid}`，写入 `user.toFirestoreMap()`（`SetOptions(merge: true)`）。
- 4 个子集合：`users/{uid}/categories`、`users/{uid}/transactions`、`users/{uid}/budgets`、`users/{uid}/savings_goals`。
- `pushChanges`：使用 `WriteBatch`（如变更超 450 条则分批提交！），`transactions` 调用 `t.toFirestoreMap(includeThumbnail: includeThumbnails)`。
- `pullChanges`：对 4 个子集合各执行 `.where('updatedAt', isGreaterThan: sinceMs).get()`，组装返回 `SyncBundle`。

### 3.6 `lib/viewmodels/auth_viewmodel.dart`
`ChangeNotifier`，构造参数：`AuthViewModel({required this._authService, required this._repository})`。
公开 API：
- Getters：`UserProfile? currentUser`, `bool isAuthenticated`, `bool isLoading`, `bool isPro`, `bool isFirebaseBacked`, `String? errorMessage`
- Methods：
  - `Future<bool> register({required String name, required String email, required String password})`
  - `Future<bool> signIn({required String email, required String password})`
  - `Future<bool> signInAsLocalDemo()`
  - `Future<void> signOut()`
  - `Future<bool> sendPasswordReset(String email)`
  - `Future<bool> updateDisplayName(String name)`
  - `Future<bool> sendEmailVerification()`
  - `Future<void> reloadUser()`
  - `Future<void> setPlanTier(PlanTier tier)`
  - `Future<void> setSyncReceiptThumbnails(bool enabled)`
  - `void clearError()`
- 监听 `_authService.authStateChanges`，登录后自动 `seedDefaultCategories(uid)` 并加载/合并本地 `UserProfile`（保留用户已选的 `planTier` 和 `syncReceiptThumbnails`）。

### 3.7 `lib/viewmodels/sync_viewmodel.dart`
`ChangeNotifier`，构造参数：`SyncViewModel({required this._repository, required this._backend, required this._prefsService, Connectivity? connectivity})`。
公开 API：
- Getters：`bool isOnline`, `bool isSyncing`, `bool isFirebaseBacked`, `int lastSyncedAtMs`, `String formattedLastSynced`, `String? statusMessage`, `String? errorMessage`
- Methods：
  - `Future<void> bindUser(UserProfile? user)`（切换用户时重置状态并读取对应 `lastSyncedAt_<uid>`）
  - `Future<bool> syncNow({required UserProfile user})`（Free 用户直接提示需 Pro 并返回 `false`；离线返回 `false`）
  - `Future<void> autoSyncOnLogin(UserProfile user)`（若 `user.isPro && isOnline`，静默执行一次 `syncNow`）
- **核心防时钟偏移铁律**：
  ```dart
  final since = await _prefsService.getLastSyncedAt(user.uid);
  final localDelta = await _repository.getModifiedSince(uid: user.uid, sinceMs: since);
  await _backend.pushChanges(
    user: user,
    bundle: localDelta,
    includeThumbnails: user.syncReceiptThumbnails,
  );
  final remoteDelta = await _backend.pullChanges(uid: user.uid, sinceMs: since);
  await _repository.mergeRemoteChanges(uid: user.uid, bundle: remoteDelta);
  int nextSync = since;
  nextSync = localDelta.maxUpdatedAt(nextSync);
  nextSync = remoteDelta.maxUpdatedAt(nextSync);
  await _prefsService.setLastSyncedAt(user.uid, nextSync);
  ```
  **绝不要用 `DateTime.now().millisecondsSinceEpoch` 当游标**，否则设备时钟快过单调计数器会漏同步软删除！

---

## 4. 避坑清单（Dart 3.13 / Flutter / Firestore）
1. Dart 3.13 推荐私有命名构造参数：`required this._authService`（避免 `prefer_initializing_formals` lint）。
2. SQLite `WHERE categoryId = ?` 永远匹配不到 `NULL`！查总预算必须用 `categoryId IS NULL`。
3. Firestore `WriteBatch` 单批上限为 500 次写入，超过 450 条请自动切分提交。
4. `connectivity_plus 7.3.2` 的 `checkConnectivity()` 返回 `List<ConnectivityResult>`，判断在线用 `results.any((r) => r != ConnectivityResult.none)`。
5. 异步 `await` 后更新状态前检查 `_isDisposed`。
6. `feat/backend-data-sync` 必须**独立编译**（不导入其他未合并分支文件），`flutter analyze --no-fatal-infos` 零报错。

---

## 5. 验收标准（DoD）
- [ ] 上述 7 个文件全部完成并符合公开 API 契约。
- [ ] `flutter analyze --no-fatal-infos` 零错误/零警告。
- [ ] `flutter test` 全部通过（含原有 `test/contract_test.dart`）。
- [ ] `git status` 确认无 `google-services.json` 或密钥。
- [ ] 分支推送到 `feat/backend-data-sync`，PR 标题规范，正文写 `Closes #3`。

---

## 6. 完整 Git 操作命令
```bash
git clone https://github.com/pingwenchao/Group2_SpendWise.git
cd Group2_SpendWise
git config user.name "SHENG JIAWEI"
git config user.email "你的GitHub绑定邮箱"
git checkout -b feat/backend-data-sync
flutter pub get
# 开发完成后验证：
flutter analyze --no-fatal-infos
flutter test
# 提交并推送：
git add .
git commit -m "feat(backend): implement SQLite repo, Firebase Auth lifecycle, and Firestore sync"
git push -u origin feat/backend-data-sync
```

---

## 7. Week 14 答辩 Q&A 预测题（提前准备）
1. **为什么 SQLite 要和 Cloud Firestore 并用，而不是只用 Firestore 离线缓存？**（答：Free 版纯本地零云读成本、SQL 过滤快、离线 CRUD 100% 稳定；Pro 版按需+登录增量同步。）
2. **离线删除一笔账单后再联网，为什么不会从云端“诈尸”回来？**（答：`isDeleted` 软删除墓碑 + `updatedAt > lastSyncedAt` 增量同步 + Last-Write-Wins。）
3. **如果换一台手机登录或者切换账号 A→B，会串数据吗？**（答：不会；所有 SQLite 查询强制 `WHERE uid = ? AND isDeleted = 0`，`lastSyncedAt` 按 `uid` 独立存储，Firestore Rules v2 限制 `request.auth.uid == userId`。）
4. **为什么 `syncNow` 的游标取 `maxUpdatedAt` 而不是 `DateTime.now()`？**（答：避免本地时钟偏移或同毫秒写入导致跳过软删除。）

---

## 8. 可直接复制的完整 AI 辅助开发 Prompt
```text
You are implementing Issue #3 (feat/backend-data-sync) for the SSW3401 Group 2 Flutter Android project `Group2_SpendWise`.
Strictly follow `docs/handoffs/01_sheng_jiawei_backend.md` and the frozen contracts on `main` (`lib/models/*`, `lib/data/repositories/spendwise_repository.dart`, `lib/data/remote/auth_service.dart`, `lib/data/remote/cloud_sync_backend.dart`).
ONLY create/edit these 7 files:
- lib/data/local/app_database.dart
- lib/data/local/prefs_service.dart
- lib/data/repositories/sqlite_spendwise_repository.dart
- lib/data/remote/firebase_auth_service.dart
- lib/data/remote/firestore_cloud_sync_backend.dart
- lib/viewmodels/auth_viewmodel.dart
- lib/viewmodels/sync_viewmodel.dart
Do NOT modify frozen models, pubspec.yaml, android/*, .github/*, lib/main.dart, or lib/app.dart.
Ensure:
1. SQLite has all 5 tables (users, categories, transactions, budgets, savings_goals) with colorValue, emailVerified, syncReceiptThumbnails, receiptThumbBase64, and 4 indexes.
2. Every active query filters `WHERE uid = ? AND isDeleted = 0`; `deleteCustomCategory` atomically reassigns linked transactions to Other and soft-deletes linked budgets; `upsertBudget` uses `categoryId IS NULL` for overall budgets.
3. `FirebaseAuthService` uses `userChanges()`, implements the full Week 9 lifecycle (register + updateDisplayName + reload, signIn, signOut, password reset, updateDisplayName, sendEmailVerification, reloadUser), and maps all 9 FirebaseAuthException codes.
4. `FirestoreCloudSyncBackend` writes `users/{uid}` and 4 subcollections with batched writes (<=450 ops/batch) and optional `includeThumbnails`.
5. `SyncViewModel` advances `lastSyncedAt` strictly using `maxUpdatedAt` across synced deltas (never `DateTime.now()`), handles connectivity_plus 7.3.2 `List<ConnectivityResult>`, and supports `autoSyncOnLogin`.
6. Use Dart 3.13 private named initializing formals (`required this._field`).
After writing, run `flutter analyze --no-fatal-infos` and `flutter test`, fixing any issues until both pass cleanly.
```
