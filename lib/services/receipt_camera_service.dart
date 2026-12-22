import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Outcome of a receipt capture or gallery selection attempt.
enum ReceiptCaptureStatus {
  captured,
  cancelled,
  permissionDenied,
  permissionPermanentlyDenied,
  error,
}

/// Structured result returned by [ReceiptCameraService] so UI screens can
/// handle camera success, user cancellation, permission degradation, and
/// storage errors without crashing.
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
      fileName!.trim().isNotEmpty;
}

typedef CameraPermissionRequester = Future<PermissionStatus> Function();
typedef AppDocumentsDirectoryProvider = Future<Directory> Function();
typedef OpenSettingsHandler = Future<bool> Function();

/// Handles on-demand camera permission checks, receipt image compression
/// (`1280x1280`, JPEG quality `75`), and private local storage under
/// `<appDocDir>/receipts/`.
///
/// Follows the Week 6 lifecycle safety guidelines and supports graceful
/// degradation (gallery pick, save without receipt, or jump to app settings)
/// when camera access is denied or unavailable.
class ReceiptCameraService {
  static const double maxImageDimension = 1280;
  static const int imageCompressionQuality = 75;
  static const String receiptsFolderName = 'receipts';

  final ImagePicker _picker;
  final CameraPermissionRequester _requestCameraPermission;
  final AppDocumentsDirectoryProvider _documentsDirectoryProvider;
  final OpenSettingsHandler _openSettingsHandler;

  int _lastTimestampMs = 0;

  ReceiptCameraService({
    ImagePicker? picker,
    CameraPermissionRequester? requestCameraPermission,
    AppDocumentsDirectoryProvider? documentsDirectoryProvider,
    OpenSettingsHandler? openSettingsHandler,
  })  : _picker = picker ?? ImagePicker(),
        _requestCameraPermission =
            requestCameraPermission ?? _defaultCameraPermissionRequester,
        _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
        _openSettingsHandler = openSettingsHandler ?? openAppSettings;

  static Future<PermissionStatus> _defaultCameraPermissionRequester() async {
    final current = await Permission.camera.status;
    if (current.isGranted || current.isLimited || current.isPermanentlyDenied) {
      return current;
    }
    return Permission.camera.request();
  }

  int _nextTimestampMs() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastTimestampMs = now > _lastTimestampMs ? now : _lastTimestampMs + 1;
    return _lastTimestampMs;
  }

  /// Requests `CAMERA` permission on demand, captures a compressed receipt
  /// photo (`1280px`, quality `75`), and saves it inside the private
  /// `receipts/` folder.
  Future<ReceiptCaptureResult> captureFromCamera() async {
    try {
      final status = await _requestCameraPermission();

      if (status.isPermanentlyDenied || status.isRestricted) {
        return const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.permissionPermanentlyDenied,
          errorMessage:
              'Camera permission is permanently denied. Open Settings to '
              'enable camera access, or choose a receipt from your gallery.',
        );
      }

      if (!status.isGranted && !status.isLimited) {
        return const ReceiptCaptureResult(
          status: ReceiptCaptureStatus.permissionDenied,
          errorMessage:
              'Camera permission was denied. You can select a receipt from '
              'your gallery or save this transaction without a photo.',
        );
      }

      return await _pickAndSave(ImageSource.camera);
    } catch (e) {
      return ReceiptCaptureResult(
        status: ReceiptCaptureStatus.error,
        errorMessage: 'Unable to open camera right now: $e',
      );
    }
  }

  /// Selects a receipt image from the device gallery, compresses it
  /// (`1280px`, quality `75`), and stores a private local copy under
  /// `receipts/`.
  Future<ReceiptCaptureResult> pickFromGallery() async {
    try {
      return await _pickAndSave(ImageSource.gallery);
    } catch (e) {
      return ReceiptCaptureResult(
        status: ReceiptCaptureStatus.error,
        errorMessage: 'Unable to pick a receipt from gallery: $e',
      );
    }
  }

  Future<ReceiptCaptureResult> _pickAndSave(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: maxImageDimension,
      maxHeight: maxImageDimension,
      imageQuality: imageCompressionQuality,
    );

    if (picked == null) {
      return const ReceiptCaptureResult(status: ReceiptCaptureStatus.cancelled);
    }

    final Uint8List bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      return const ReceiptCaptureResult(
        status: ReceiptCaptureStatus.error,
        errorMessage: 'The selected receipt image is empty.',
      );
    }

    final Directory docDir = await _documentsDirectoryProvider();
    final Directory receiptsDir = Directory(
      p.join(docDir.path, receiptsFolderName),
    );
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }

    final String fileName = 'receipt_${_nextTimestampMs()}.jpg';
    final File targetFile = File(p.join(receiptsDir.path, fileName));
    await targetFile.writeAsBytes(bytes, flush: true);

    return ReceiptCaptureResult(
      status: ReceiptCaptureStatus.captured,
      fileName: fileName,
      fileSizeBytes: bytes.length,
      bytes: bytes,
    );
  }

  /// Safely resolves a persisted [fileName] inside the private `receipts/`
  /// directory. Rejects blank values and path traversal attempts, and returns
  /// `null` if the file does not exist on this device (honest cross-device
  /// degradation).
  Future<File?> resolveReceiptFile(String? fileName) async {
    final safeName = _sanitizeFileName(fileName);
    if (safeName == null) return null;

    try {
      final Directory docDir = await _documentsDirectoryProvider();
      final String receiptsRoot = p.normalize(
        p.join(docDir.path, receiptsFolderName),
      );
      final String candidatePath = p.normalize(p.join(receiptsRoot, safeName));

      if (!p.isWithin(receiptsRoot, candidatePath)) {
        return null;
      }

      final File file = File(candidatePath);
      if (await file.exists()) {
        return file;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Safely deletes a local receipt file if present, ignoring missing-file or
  /// storage errors so transaction deletion is never blocked.
  Future<void> deleteReceiptFile(String? fileName) async {
    try {
      final File? file = await resolveReceiptFile(fileName);
      if (file != null && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore missing or inaccessible files during cleanup.
    }
  }

  /// Opens the operating system's application settings screen so the user can
  /// re-enable a permanently denied camera permission.
  Future<bool> openSettings() async {
    try {
      return await _openSettingsHandler();
    } catch (_) {
      return false;
    }
  }

  String? _sanitizeFileName(String? fileName) {
    if (fileName == null) return null;
    final trimmed = fileName.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('/') ||
        trimmed.contains('\\') ||
        trimmed.contains('..') ||
        p.basename(trimmed) != trimmed) {
      return null;
    }
    return trimmed;
  }
}
