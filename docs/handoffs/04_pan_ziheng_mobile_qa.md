# SpendWise v2 开发交接说明书 — 04 Mobile Integration / Testing

## 1. 任务基本信息与硬红线
- **负责人：** PAN ZIHENG（Matric: `226922` · GitHub: `@pannnnn-cyber` · Email: `226922@student.upm.edu.my`）
- **关联 Issue：** https://github.com/pingwenchao/Group2_SpendWise/issues/6
- **目标分支：** `feat/camera-and-tests`
- **核心目标：** 拿满 **Rubric B 移动硬件能力（2 分）** + 完整融入老师 **Week 6 / Week 8 / Week 11** 三大核心技巧（防崩溃生命周期、Spark 免费版 `<150 KB` Base64 缩略图、无障碍 TTS 语音月度摘要）+ 自动化测试与 15 条手工测试清单。

### 允许新建 / 修改的文件（零跨分支冲突）
- `lib/services/receipt_camera_service.dart`
- `lib/services/receipt_thumbnail_service.dart`
- `lib/services/tts_summary_service.dart`
- `lib/widgets/receipt_viewer_page.dart`
- `test/*`（新增专项测试文件，保留原有 `test/contract_test.dart`）
- `docs/functional_test_cases.md`

### 严禁修改的冻结文件 & 独立编译规则
- 禁止修改 `lib/models/*`、`lib/data/*`、`pubspec.yaml`、`android/*`、`.github/*`、`lib/main.dart`、`lib/app.dart`。
- **必须独立编译通过 CI！** 只依赖 `main` 上已有的包与冻结契约。

---

## 2. 逐文件详细技术规格与统一公开 API

### 2.1 `lib/services/receipt_camera_service.dart`
封装 `image_picker` + `permission_handler` + `path_provider`（吸收 Week 6 生命周期防崩溃规范）：
```dart
enum ReceiptCaptureStatus {
  captured,
  cancelled,
  permissionDenied,
  permissionPermanentlyDenied,
  error,
}

class ReceiptCaptureResult {
  final ReceiptCaptureStatus status;
  final String? fileName;
  final int? fileSizeBytes;
  final Uint8List? bytes;
  final String? errorMessage;

  const ReceiptCaptureResult({
    required this.status,
    this.fileName,
    this.fileSizeBytes,
    this.bytes,
    this.errorMessage,
  });

  bool get isCaptured =>
      status == ReceiptCaptureStatus.captured &&
      fileName != null &&
      fileName!.isNotEmpty;
}
```
核心方法：
- `Future<ReceiptCaptureResult> captureFromCamera()`：
  1. **按需**检查并请求 `Permission.camera`；
  2. 若 `isDenied` 返回 `permissionDenied`（友好文案提示可改用相册或无图保存）；
  3. 若 `isPermanentlyDenied` 返回 `permissionPermanentlyDenied`（UI 可提示调用 `openSettings()`）；
  4. 调用 `_picker.pickImage(source: ImageSource.camera, maxWidth: 1280, maxHeight: 1280, imageQuality: 75)`；
  5. 取消返回 `cancelled`；
  6. 读取字节并保存到 `<appDocDir>/receipts/receipt_<timestamp>.jpg`（使用 `path.join` 与 `Directory.create(recursive: true)`）；
  7. 返回 `captured` + `fileName` + `fileSizeBytes` + `bytes`（便于同时生成缩略图）。
- `Future<ReceiptCaptureResult> pickFromGallery()`：同上压缩并存入 `receipts/`。
- `Future<File?> resolveReceiptFile(String? fileName)`：安全检查 `fileName` 不为空且无路径穿越，存在则返回 `File`，否则 `null`（换设备后诚实降级）。
- `Future<void> deleteReceiptFile(String? fileName)`：安全删除本地文件（忽略不存在异常）。
- `Future<bool> openSettings()`：调用 `openAppSettings()`。

### 2.2 `lib/services/receipt_thumbnail_service.dart`
吸收老师 **Week 8 `CloudStoragePage`** 的核心绝活：Spark 免费版无需付费 Firebase Storage，使用 `dart:ui` `instantiateImageCodec` 缩放压缩，严格控制 Base64 `< 150 KB`（远低于 Firestore 单文档 1 MiB 上限）。
- 常量：`static const int maxBase64Length = 150000;`
- 方法：
  - `Future<String?> encodeCompactThumbnail(Uint8List rawBytes)`：
    - 若原字节 Base64 已 `<= maxBase64Length`，直接返回；
    - 否则按 `targetWidth` 依次尝试 `[400, 320, 240, 180]`，通过 `ui.instantiateImageCodec` → `getNextFrame()` → `toByteData(format: ui.ImageByteFormat.png)`，每轮结束严格调用 **`frame.image.dispose(); codec.dispose();`** 释放内存！
    - 任意一步达到 `<= maxBase64Length` 即返回 `base64Encode(bytes)`；失败或仍超限则安全返回 `null`（不阻塞主流程）。
  - `Uint8List? decodeThumbnail(String? base64Data)`：安全 `try/catch` 解码 `base64Decode`，非法字符串返回 `null`。
  - `int approxByteSize(String base64Data)`：估算原始字节大小供 UI 展示。

### 2.3 `lib/services/tts_summary_service.dart`
吸收老师 **Week 11 `TtsPage`** 的 `flutter_tts` 无障碍播报（为 Dashboard 右上角喇叭按钮提供支持）：
- `ChangeNotifier`（或配合回调通知播放状态变化）：
  - `bool get isSpeaking`
  - `static String buildMonthlySummaryScript({required String monthLabel, required double totalIncome, required double totalExpense, required double netBalance, required String budgetStatusText})`：生成简洁自然的英文播报文本（例如 `"In December 2026, your total income is 1200 ringgit, expenses are 450 ringgit, leaving a net balance of 750 ringgit. Your budget status is On Track."`）。
  - `Future<void> init()`：绑定 `setStartHandler` / `setCompletionHandler` / `setCancelHandler` / `setErrorHandler`（语速 `0.5`、音高 `1.0`、语言优先 `en-US`）。
  - `Future<void> speakSummary(String text)`：先 `stop()` 再 `speak(text)`。
  - `Future<void> stop()`。
  - `void dispose()`：释放 `_flutterTts.stop()`。
- **关键防崩溃原则**：所有 `_flutterTts` 调用必须用 `try/catch` 包裹（因为无语音引擎的 CI、Widget 测试或精简版模拟器会抛 `MissingPluginException`）。

### 2.4 `lib/widgets/receipt_viewer_page.dart`
全屏深色收据查看页（同时兼容本地高清原图和云端同步来的 Base64 缩略图）：
```dart
class ReceiptViewerPage extends StatelessWidget {
  final File? localFile;
  final String? thumbBase64;
  final String title;
  final String? sizeLabel; // e.g. "138 KB · Local Original" or "62 KB · Cloud Thumbnail"
}
```
- 支持 `InteractiveViewer(minScale: 1.0, maxScale: 4.5)` 双指缩放和平移。
- 优先显示 `localFile`（如存在）；否则解码 `thumbBase64` 显示云端压缩缩略图并标注 `"Compact Cloud Thumbnail"`；两者皆无则诚实显示 `"Receipt image is stored on the original device only."`。
- AppBar 显示标题、尺寸/来源胶囊及关闭按钮（≥48dp）。

### 2.5 自动化测试（`test/`）
保留 `test/contract_test.dart`，新增至少 2 个测试文件：
- `test/mobile_services_test.dart`：
  - `ReceiptCaptureResult.isCaptured` 各种状态判断（`captured` / `cancelled` / `permissionDenied` / `permissionPermanentlyDenied` / `error`）。
  - `ReceiptThumbnailService.decodeThumbnail` 合法/非法 Base64 防崩溃与 `approxByteSize` 测试。
  - `TtsSummaryService.buildMonthlySummaryScript` 输出格式断言 + 无平台通道下 `speakSummary`/`stop` 不抛异常。
  - `ReceiptViewerPage` Widget 测试（云端缩略图缺失提示与正常渲染）。
- `test/sync_and_isolation_test.dart`：
  - 使用 `FakeSpendWiseRepository` + `FakeCloudSyncBackend` 模拟两台设备同步：创建 → 修改 → 软删除墓碑传播（删除的记录不会复活）→ 可选 `includeThumbnails: true/false` 开关验证。

### 2.6 `docs/functional_test_cases.md`
完整编写 **15 条手工测试用例表（`TC-01`–`TC-15`）**，覆盖：
Auth 注册/登录/重置密码/错误处理、收支 CRUD 与校验、7 默认分类（含 `Other`）、自定义分类删除重分配与预算软删除、总预算与分类预算、Pro 80%/100% 即时预警、History 搜索筛选与 `With Receipt`、左滑删除 Undo、交互式 `fl_chart` 图表、相机压缩与权限拒绝降级、Spark `<150 KB` 缩略图云同步、TTS 语音摘要播报、SQLite 离线持久化与多账号隔离、PDF/CSV 导出分享、Savings Goals 与自适应 `NavigationBar`/`NavigationRail` + Dark Mode。每条附 Emulator / Physical Device 勾选列和底部缺陷记录表。

---

## 3. 避坑清单
1. 老师 Week 6 示例用的是裸 `CameraController`，而 Proposal 明确选用 `image_picker` + `permission_handler`（更稳定兼容真机与模拟器）；请在 Final Report 里把两者对比写进技术选型加分！
2. `dart:ui` 编码后的 `ui.Image` 与 `ui.Codec` **必须** `dispose()`，防止 Android 内存溢出。
3. `flutter_tts` 在 `flutter test` 环境没有原生插件，务必吞掉 `MissingPluginException` 或支持注入测试 mock。
4. 记得使用 `mounted` 检查和 `.withValues(alpha: ...)`。

---

## 4. 验收标准（DoD）
- [ ] 4 个 Dart 服务/组件文件 + 2 个测试文件 + `docs/functional_test_cases.md` 全部完成。
- [ ] `flutter analyze --no-fatal-infos` 零报错。
- [ ] `flutter test` 全部通过（含原有 6 项契约测试 + 新增全部测试）。
- [ ] 分支推送 `feat/camera-and-tests`，PR 正文写 `Closes #6`。

---

## 5. 完整 Git 操作命令
```bash
git clone https://github.com/pingwenchao/Group2_SpendWise.git
cd Group2_SpendWise
git config user.name "PAN ZIHENG"
git config user.email "你的GitHub绑定邮箱"
git checkout -b feat/camera-and-tests
flutter pub get
flutter analyze --no-fatal-infos
flutter test
git add .
git commit -m "feat(mobile-qa): add receipt camera, Spark thumbnail resizer, TTS summary, and QA tests"
git push -u origin feat/camera-and-tests
```

---

## 6. Week 14 答辩 Q&A 预测题
1. **如果用户拒绝了相机权限，App 会崩溃吗？**（答：不会；`ReceiptCameraService` 捕获 `permissionDenied`/`permissionPermanentlyDenied`，返回明确降级状态，允许从相册选取、无图保存或跳转系统设置。）
2. **为什么要限制收据云缩略图 `<150 KB` 而不是直接上传原图？**（答：Firebase Spark 免费版不含 Cloud Storage，Firestore 单文档上限为 1 MiB；按需缩放编码保持零成本且不超限，原图仍留本地保障隐私。）
3. **CI 里没有真机和真实 Firebase，自动化测试怎么跑？**（答：全部服务支持无网络/无硬件安全降级，仓库测试使用 `FakeSpendWiseRepository` 与 `FakeCloudSyncBackend` 实现确定性 CI。）

---

## 7. 可直接复制的完整 AI 辅助开发 Prompt
```text
You are implementing Issue #6 (feat/camera-and-tests) for the SSW3401 Group 2 Flutter Android project `Group2_SpendWise`.
Strictly follow `docs/handoffs/04_pan_ziheng_mobile_qa.md` and depend ONLY on files on `main`.
ONLY create/edit these files:
- lib/services/receipt_camera_service.dart
- lib/services/receipt_thumbnail_service.dart
- lib/services/tts_summary_service.dart
- lib/widgets/receipt_viewer_page.dart
- test/mobile_services_test.dart
- test/sync_and_isolation_test.dart
- docs/functional_test_cases.md
Do NOT delete or break `test/contract_test.dart`, and do NOT modify frozen files, pubspec.yaml, android/*, .github/*, lib/main.dart, or lib/app.dart.
Requirements:
1. ReceiptCameraService: on-demand CAMERA permission (permission_handler), image_picker compression (1280px, quality 75), save under app doc `receipts/`, return compressed fileSizeBytes & bytes, graceful gallery/manual/settings fallback.
2. ReceiptThumbnailService: Week 8 `dart:ui` `instantiateImageCodec` progressive resize (400->320->240->180) producing Base64 <= 150,000 chars, properly disposing codec/frame.
3. TtsSummaryService: Week 11 `flutter_tts` accessible monthly summary narrator with full try/catch safety for headless/test environments.
4. ReceiptViewerPage: dark full-screen InteractiveViewer (1.0x-4.5x) supporting local File OR Base64 cloud thumbnail fallback.
5. Add deterministic unit/widget tests covering camera status, thumbnail decoding, TTS script & headless safety, ReceiptViewerPage, and 2-device sync with soft deletes & thumbnail toggle.
6. Write 15 manual test cases (TC-01 to TC-15) in `docs/functional_test_cases.md`.
Run `flutter analyze --no-fatal-infos` and `flutter test` until green.
```
