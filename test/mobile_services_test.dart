import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/services/receipt_camera_service.dart';
import 'package:spendwise/services/receipt_thumbnail_service.dart';
import 'package:spendwise/services/tts_summary_service.dart';
import 'package:spendwise/widgets/receipt_viewer_page.dart';

/// Valid 1x1 transparent PNG payload for deterministic offline widget/unit tests.
final Uint8List _kTinyValidPng = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _FakeImagePicker extends ImagePicker {
  final XFile? nextFile;
  ImageSource? lastSource;
  double? lastMaxWidth;
  double? lastMaxHeight;
  int? lastImageQuality;

  _FakeImagePicker({this.nextFile});

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastSource = source;
    lastMaxWidth = maxWidth;
    lastMaxHeight = maxHeight;
    lastImageQuality = imageQuality;
    return nextFile;
  }
}

void main() {
  group('ReceiptCaptureResult.isCaptured', () {
    test('returns true only when status is captured and fileName is non-empty',
        () {
      expect(
        ReceiptCaptureResult(
          status: ReceiptCaptureStatus.captured,
          fileName: 'receipt_1001.jpg',
          fileSizeBytes: _kTinyValidPng.length,
          bytes: _kTinyValidPng,
        ).isCaptured,
        isTrue,
      );

      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.captured,
          fileName: null,
        ).isCaptured,
        isFalse,
      );
      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.captured,
          fileName: '',
        ).isCaptured,
        isFalse,
      );
      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.captured,
          fileName: '   ',
        ).isCaptured,
        isFalse,
      );
      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.cancelled,
          fileName: 'receipt_1.jpg',
        ).isCaptured,
        isFalse,
      );
      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.permissionDenied,
          errorMessage: 'Denied',
        ).isCaptured,
        isFalse,
      );
      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.permissionPermanentlyDenied,
          errorMessage: 'Permanently denied',
        ).isCaptured,
        isFalse,
      );
      expect(
        const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.error,
          errorMessage: 'Disk full',
        ).isCaptured,
        isFalse,
      );
    });
  });

  group('ReceiptCameraService', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('spendwise_camera_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('degrades gracefully when camera permission is denied', () async {
      final service = ReceiptCameraService(
        picker: _FakeImagePicker(nextFile: XFile.fromData(_kTinyValidPng)),
        requestCameraPermission: () async => PermissionStatus.denied,
        documentsDirectoryProvider: () async => tempDir,
      );

      final result = await service.captureFromCamera();

      expect(result.status, ReceiptCaptureStatus.permissionDenied);
      expect(result.isCaptured, isFalse);
      expect(result.errorMessage, contains('gallery'));
    });

    test('degrades gracefully when camera permission is permanently denied',
        () async {
      final service = ReceiptCameraService(
        picker: _FakeImagePicker(nextFile: XFile.fromData(_kTinyValidPng)),
        requestCameraPermission: () async => PermissionStatus.permanentlyDenied,
        documentsDirectoryProvider: () async => tempDir,
      );

      final result = await service.captureFromCamera();

      expect(result.status, ReceiptCaptureStatus.permissionPermanentlyDenied);
      expect(result.isCaptured, isFalse);
      expect(result.errorMessage, contains('Settings'));
    });

    test(
        'captures compressed image (1280px/75), saves under receipts/, and resolves/deletes safely',
        () async {
      final picker = _FakeImagePicker(
        nextFile: XFile.fromData(_kTinyValidPng, name: 'raw.jpg'),
      );
      final service = ReceiptCameraService(
        picker: picker,
        requestCameraPermission: () async => PermissionStatus.granted,
        documentsDirectoryProvider: () async => tempDir,
      );

      final result = await service.captureFromCamera();

      expect(result.isCaptured, isTrue);
      expect(result.fileName, startsWith('receipt_'));
      expect(result.fileName, endsWith('.jpg'));
      expect(result.fileSizeBytes, _kTinyValidPng.length);
      expect(result.bytes, _kTinyValidPng);
      expect(picker.lastSource, ImageSource.camera);
      expect(picker.lastMaxWidth, 1280);
      expect(picker.lastMaxHeight, 1280);
      expect(picker.lastImageQuality, 75);

      final resolved = await service.resolveReceiptFile(result.fileName);
      expect(resolved, isNotNull);
      expect(resolved!.existsSync(), isTrue);
      expect(p.basename(p.dirname(resolved.path)), 'receipts');

      // Path traversal attempts must always be rejected.
      expect(await service.resolveReceiptFile('../outside.jpg'), isNull);
      expect(await service.resolveReceiptFile('nested/file.jpg'), isNull);
      expect(await service.resolveReceiptFile(r'nested\file.jpg'), isNull);
      expect(await service.resolveReceiptFile(''), isNull);

      await service.deleteReceiptFile(result.fileName);
      expect(await service.resolveReceiptFile(result.fileName), isNull);
      // Deleting a non-existent file should not throw.
      await service.deleteReceiptFile('does_not_exist.jpg');
    });

    test('returns cancelled when user dismisses picker and supports gallery',
        () async {
      final cancelledService = ReceiptCameraService(
        picker: _FakeImagePicker(nextFile: null),
        requestCameraPermission: () async => PermissionStatus.granted,
        documentsDirectoryProvider: () async => tempDir,
      );

      final cancelled = await cancelledService.captureFromCamera();
      expect(cancelled.status, ReceiptCaptureStatus.cancelled);
      expect(cancelled.isCaptured, isFalse);

      final galleryPicker = _FakeImagePicker(
        nextFile: XFile.fromData(_kTinyValidPng, name: 'gallery.jpg'),
      );
      final galleryService = ReceiptCameraService(
        picker: galleryPicker,
        requestCameraPermission: () async => PermissionStatus.denied,
        documentsDirectoryProvider: () async => tempDir,
        openSettingsHandler: () async => true,
      );

      final galleryResult = await galleryService.pickFromGallery();
      expect(galleryResult.isCaptured, isTrue);
      expect(galleryPicker.lastSource, ImageSource.gallery);
      expect(await galleryService.openSettings(), isTrue);
    });
  });

  group('ReceiptThumbnailService', () {
    const service = ReceiptThumbnailService();

    test('decodeThumbnail handles valid, empty, and malformed Base64 safely',
        () {
      final validBase64 = base64Encode(_kTinyValidPng);
      final decoded = service.decodeThumbnail(validBase64);

      expect(decoded, isNotNull);
      expect(decoded, _kTinyValidPng);
      expect(service.decodeThumbnail(null), isNull);
      expect(service.decodeThumbnail(''), isNull);
      expect(service.decodeThumbnail('   '), isNull);
      expect(service.decodeThumbnail('%%%NOT_VALID_BASE64%%%'), isNull);
    });

    test('approxByteSize estimates raw byte counts accurately', () {
      expect(service.approxByteSize(''), 0);
      expect(service.approxByteSize('   '), 0);
      expect(service.approxByteSize(base64Encode([1])), 1); // 'AQ=='
      expect(service.approxByteSize(base64Encode([1, 2])), 2); // 'AQI='
      expect(service.approxByteSize(base64Encode([1, 2, 3])), 3); // 'AQID'
      expect(
        service.approxByteSize(base64Encode(_kTinyValidPng)),
        _kTinyValidPng.length,
      );
    });

    test('encodeCompactThumbnail returns compact Base64 <= 150000 chars',
        () async {
      expect(await service.encodeCompactThumbnail(Uint8List(0)), isNull);

      final encoded = await service.encodeCompactThumbnail(_kTinyValidPng);
      expect(encoded, isNotNull);
      expect(encoded!.length, lessThanOrEqualTo(ReceiptThumbnailService.maxBase64Length));
      expect(service.decodeThumbnail(encoded), _kTinyValidPng);
    });
  });

  group('TtsSummaryService', () {
    test('buildMonthlySummaryScript formats natural English summary', () {
      final script = TtsSummaryService.buildMonthlySummaryScript(
        monthLabel: 'December 2026',
        totalIncome: 1200,
        totalExpense: 450,
        netBalance: 750,
        budgetStatusText: 'On Track',
      );

      expect(
        script,
        'In December 2026, your total income is 1200 ringgit, expenses are '
        '450 ringgit, leaving a net balance of 750 ringgit. Your budget '
        'status is On Track.',
      );

      final deficitScript = TtsSummaryService.buildMonthlySummaryScript(
        monthLabel: 'January 2027',
        totalIncome: 500.50,
        totalExpense: 620.75,
        netBalance: -120.25,
        budgetStatusText: 'Over Budget',
      );

      expect(deficitScript, contains('500.50 ringgit'));
      expect(deficitScript, contains('620.75 ringgit'));
      expect(deficitScript, contains('minus 120.25 ringgit'));
      expect(deficitScript, contains('Over Budget'));
    });

    test('speakSummary, stop, and dispose never crash without platform channel',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final tts = TtsSummaryService();

      await tts.init();
      await tts.speakSummary('In December 2026, your budget status is On Track.');
      await tts.stop();

      expect(tts.isSpeaking, isFalse);
      expect(() => tts.dispose(), returnsNormally);
    });
  });

  group('ReceiptViewerPage Widget Tests', () {
    testWidgets('shows honest fallback message when neither file nor thumbnail exists',
        (tester) async {
      tester.view.physicalSize = const Size(400, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: ReceiptViewerPage(
            localFile: null,
            thumbBase64: null,
            title: 'Lunch Receipt',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lunch Receipt'), findsOneWidget);
      expect(
        find.text('Receipt image is stored on the original device only.'),
        findsOneWidget,
      );
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders Base64 cloud thumbnail inside InteractiveViewer with badge',
        (tester) async {
      tester.view.physicalSize = const Size(400, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final validThumb = base64Encode(_kTinyValidPng);

      await tester.pumpWidget(
        MaterialApp(
          home: ReceiptViewerPage(
            localFile: null,
            thumbBase64: validThumb,
            title: 'Bookshop Receipt',
            sizeLabel: '62 KB · Cloud Thumbnail',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bookshop Receipt'), findsOneWidget);
      expect(find.text('62 KB · Cloud Thumbnail'), findsOneWidget);
      expect(find.text('Compact Cloud Thumbnail'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      final closeBtnSize = tester.getSize(find.byTooltip('Close receipt viewer'));
      expect(closeBtnSize.width, greaterThanOrEqualTo(48));
      expect(closeBtnSize.height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });

    testWidgets('prioritizes local original file when present on device',
        (tester) async {
      final tempDir =
          Directory.systemTemp.createTempSync('spendwise_viewer_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final localReceipt = File(p.join(tempDir.path, 'receipt_local.png'))
        ..writeAsBytesSync(_kTinyValidPng);

      await tester.pumpWidget(
        MaterialApp(
          home: ReceiptViewerPage(
            localFile: localReceipt,
            thumbBase64: base64Encode(_kTinyValidPng),
            title: 'Campus Cafe',
            sizeLabel: '138 KB · Local Original',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Campus Cafe'), findsOneWidget);
      expect(find.text('138 KB · Local Original'), findsOneWidget);
      // Cloud thumbnail banner should not show when local original is active.
      expect(find.text('Compact Cloud Thumbnail'), findsNothing);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Phase 1: ExchangeRateService & Multilingual TTS', () {
    test('ExchangeRateService handles offline fallback, JPY rounding, custom rate, and live fetch',
        () async {
      final fx = ExchangeRateService(
        remoteFetcher: () async => {
          'MYR': 1.0,
          'CNY': 1.60,
          'JPY': 35.0,
        },
      );

      // Offline fallback conversion works before refresh.
      final fallbackMyr = fx.convert(100, from: 'CNY', to: 'MYR');
      expect(fallbackMyr, greaterThan(50));
      expect(fallbackMyr, lessThan(70));

      // Custom rate override takes priority.
      expect(fx.convert(100, from: 'CNY', to: 'MYR', customRate: 0.65), 65.0);

      // Live refresh updates pivot rates and JPY rounds to 0 decimals.
      final refreshed = await fx.refreshRates();
      expect(refreshed, isTrue);
      expect(fx.hasLiveRates, isTrue);
      expect(fx.convert(100, from: 'CNY', to: 'MYR'), 62.5);
      expect(fx.convert(10.55, from: 'MYR', to: 'JPY'), 369.0);
    });

    test('TtsSummaryService builds natural Chinese and multi-currency scripts',
        () {
      final zhScript = TtsSummaryService.buildMonthlySummaryScript(
        monthLabel: '2026年12月',
        totalIncome: 3000,
        totalExpense: 1250.5,
        netBalance: 1749.5,
        budgetStatusText: '正常 (42%)',
        languageCode: 'zh',
        currencyCode: 'CNY',
      );
      expect(zhScript, contains('2026年12月'));
      expect(zhScript, contains('3000元'));
      expect(zhScript, contains('1250.50元'));
      expect(zhScript, contains('1749.50元'));
      expect(zhScript, contains('正常 (42%)'));

      final enUsdScript = TtsSummaryService.buildMonthlySummaryScript(
        monthLabel: 'December 2026',
        totalIncome: 500,
        totalExpense: 120,
        netBalance: 380,
        budgetStatusText: 'On Track',
        languageCode: 'en',
        currencyCode: 'USD',
      );
      expect(enUsdScript, contains('500 dollars'));
      expect(enUsdScript, contains('120 dollars'));
      expect(enUsdScript, contains('380 dollars'));
    });
  });
}
