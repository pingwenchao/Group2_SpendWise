import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../services/receipt_thumbnail_service.dart';

/// Full-screen dark receipt viewer supporting pinch-to-zoom (`1.0x`–`4.5x`)
/// for either a locally stored compressed receipt photo or a synced Spark-plan
/// `<150 KB` Base64 cloud thumbnail.
class ReceiptViewerPage extends StatelessWidget {
  final File? localFile;
  final String? thumbBase64;
  final String title;
  final String? sizeLabel;

  static const ReceiptThumbnailService _thumbnailService =
      ReceiptThumbnailService();

  const ReceiptViewerPage({
    super.key,
    this.localFile,
    this.thumbBase64,
    this.title = 'Receipt',
    this.sizeLabel,
  });

  bool _hasReadableLocalFile() {
    final File? file = localFile;
    if (file == null) return false;
    try {
      return file.existsSync();
    } catch (_) {
      return false;
    }
  }

  String _resolveSizeLabel({
    required bool showingLocal,
    required Uint8List? thumbBytes,
    required AppLocalizations? l10n,
  }) {
    if (sizeLabel != null && sizeLabel!.trim().isNotEmpty) {
      return sizeLabel!.trim();
    }
    if (showingLocal) {
      try {
        final int bytes = localFile!.lengthSync();
        return '${_formatBytes(bytes)} · ${l10n?.receiptViewerLocalOriginal ?? 'Local Original'}';
      } catch (_) {
        return l10n?.receiptViewerLocalOriginal ?? 'Local Original';
      }
    }
    if (thumbBytes != null) {
      return '${_formatBytes(thumbBytes.length)} · ${l10n?.receiptViewerCloudThumb ?? 'Cloud Thumbnail'}';
    }
    return l10n?.receiptViewerDeviceOnly ?? 'Device Only';
  }

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    final int kb = (bytes / 1024).ceil();
    return '$kb KB';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final bool hasLocal = _hasReadableLocalFile();
    final Uint8List? thumbBytes =
        hasLocal ? null : _thumbnailService.decodeThumbnail(thumbBase64);
    final bool hasThumb = thumbBytes != null;
    final String effectiveLabel = _resolveSizeLabel(
      showingLocal: hasLocal,
      thumbBytes: thumbBytes,
      l10n: l10n,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F0E),
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.88),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: l10n?.receiptViewerClose ?? 'Close receipt viewer',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                effectiveLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!hasLocal && hasThumb)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: const Color(0xFF0F766E).withValues(alpha: 0.28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cloud_done_rounded,
                      size: 16,
                      color: Color(0xFF6EE7B7),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n?.receiptViewerCloudThumb ??
                            'Compact Cloud Thumbnail',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFD1FAE5),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: hasLocal
                  ? _buildZoomableViewer(
                      child: Image.file(
                        localFile!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => _buildUnavailableState(l10n),
                      ),
                    )
                  : hasThumb
                      ? _buildZoomableViewer(
                          child: Image.memory(
                            thumbBytes,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                _buildUnavailableState(l10n),
                          ),
                        )
                      : _buildUnavailableState(l10n),
            ),
            if (hasLocal || hasThumb)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.zoom_in_rounded,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n?.receiptViewerZoomHint ??
                            'Pinch to zoom (1.0x–4.5x) · Drag to pan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildZoomableViewer({required Widget child}) {
    return InteractiveViewer(
      minScale: 1.0,
      maxScale: 4.5,
      boundaryMargin: const EdgeInsets.all(24),
      child: Center(child: child),
    );
  }

  Widget _buildUnavailableState(AppLocalizations? l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 28,
                  color: Color(0xFF6EE7B7),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n?.receiptViewerUnavailableTitle ??
                    'Receipt image is stored on the original device only.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n?.receiptViewerUnavailableBody ??
                    'Full receipt photos remain private on the device where they '
                        'were captured. Enable Pro thumbnail sync in Profile to '
                        'preview compact receipts across devices.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
