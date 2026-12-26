import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'data/local/prefs_service.dart';
import 'data/remote/auth_service.dart';
import 'data/remote/cloud_sync_backend.dart';
import 'data/remote/firebase_auth_service.dart';
import 'data/remote/firestore_cloud_sync_backend.dart';
import 'data/repositories/sqlite_spendwise_repository.dart';
import 'services/exchange_rate_service.dart';
import 'services/receipt_camera_service.dart';
import 'services/receipt_thumbnail_service.dart';
import 'services/report_export_service.dart';
import 'services/tts_summary_service.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  } catch (_) {
    // Headless / test environments may not implement system UI mode channels.
  }

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    firebaseReady = false;
    debugPrint('SpendWise Firebase init fallback (local offline mode): $e');
  }

  final prefsService = PrefsService();
  final themeViewModel = ThemeViewModel();
  await themeViewModel.load();

  final settingsViewModel = SettingsViewModel(
    prefsService: prefsService,
    exchangeRateService: ExchangeRateService(prefsService: prefsService),
  );
  await settingsViewModel.load();

  final repository = SqliteSpendWiseRepository();
  final AuthService authService =
      firebaseReady ? FirebaseAuthService() : LocalPreviewAuthService();
  final CloudSyncBackend syncBackend =
      firebaseReady ? FirestoreCloudSyncBackend() : FakeCloudSyncBackend();

  runApp(
    SpendWiseApp(
      firebaseReady: firebaseReady,
      repository: repository,
      authService: authService,
      syncBackend: syncBackend,
      prefsService: prefsService,
      themeViewModel: themeViewModel,
      settingsViewModel: settingsViewModel,
      cameraService: ReceiptCameraService(),
      thumbnailService: const ReceiptThumbnailService(),
      ttsService: TtsSummaryService(),
      exportService: const ReportExportService(),
    ),
  );
}
