import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Encodes and decodes compact `<150 KB` Base64 receipt thumbnails using
/// `dart:ui`'s `instantiateImageCodec` progressive resize pattern (Week 8).
///
/// Designed for Firebase's free Spark plan so optional receipt thumbnails can
/// sync safely inside Cloud Firestore documents (well under the 1 MiB document
/// limit) without requiring paid Firebase Storage.
class ReceiptThumbnailService {
  /// Maximum allowed Base64 string length (~112 KB raw bytes, safely under
  /// 150 KB and far below Firestore's 1 MiB document limit).
  static const int maxBase64Length = 150000;

  /// Progressive target widths attempted in descending order until the
  /// encoded Base64 fits within [maxBase64Length].
  static const List<int> progressiveWidths = [400, 320, 240, 180];

  /// Maximum Base64 length allowed for user avatars (~45 KB raw bytes),
  /// safely fitting inside Firestore user documents on Spark free tier.
  static const int maxAvatarBase64Length = 60000;

  /// Progressive widths attempted for square-ish avatar thumbnails.
  static const List<int> avatarProgressiveWidths = [220, 160, 128, 96];

  const ReceiptThumbnailService();

  /// Produces a compact avatar Base64 payload `<= [maxAvatarBase64Length]` chars.
  Future<String?> encodeAvatarThumbnail(Uint8List rawBytes) async {
    if (rawBytes.isEmpty) return null;

    final String directEncoded = base64Encode(rawBytes);
    if (directEncoded.length <= maxAvatarBase64Length) {
      return directEncoded;
    }

    for (final int targetWidth in avatarProgressiveWidths) {
      ui.Codec? codec;
      ui.FrameInfo? frame;
      try {
        codec = await ui.instantiateImageCodec(
          rawBytes,
          targetWidth: targetWidth,
        );
        frame = await codec.getNextFrame();
        final ByteData? byteData = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (byteData != null) {
          final Uint8List pngBytes = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
          final String encoded = base64Encode(pngBytes);
          if (encoded.length <= maxAvatarBase64Length) {
            return encoded;
          }
        }
      } catch (_) {
        // Safely swallow decoding errors and try the next fallback width.
      } finally {
        frame?.image.dispose();
        codec?.dispose();
      }
    }

    return null;
  }

  /// Produces a compact Base64 thumbnail `<= [maxBase64Length]` characters.
  ///
  /// Returns immediately if [rawBytes] already encodes within the limit;
  /// otherwise progressively downscales through [progressiveWidths] while
  /// strictly disposing `frame.image` and `codec` after every attempt to
  /// prevent native memory leaks on Android. Returns `null` safely if decoding
  /// fails or the image still exceeds the limit.
  Future<String?> encodeCompactThumbnail(Uint8List rawBytes) async {
    if (rawBytes.isEmpty) return null;

    final String directEncoded = base64Encode(rawBytes);
    if (directEncoded.length <= maxBase64Length) {
      return directEncoded;
    }

    for (final int targetWidth in progressiveWidths) {
      ui.Codec? codec;
      ui.FrameInfo? frame;
      try {
        codec = await ui.instantiateImageCodec(
          rawBytes,
          targetWidth: targetWidth,
        );
        frame = await codec.getNextFrame();
        final ByteData? byteData = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (byteData != null) {
          final Uint8List pngBytes = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
          final String encoded = base64Encode(pngBytes);
          if (encoded.length <= maxBase64Length) {
            return encoded;
          }
        }
      } catch (_) {
        // Safely swallow decoding errors and try the next fallback width.
      } finally {
        frame?.image.dispose();
        codec?.dispose();
      }
    }

    return null;
  }

  /// Safely decodes a Base64 thumbnail string back into raw image bytes.
  /// Returns `null` when [base64Data] is empty or malformed.
  Uint8List? decodeThumbnail(String? base64Data) {
    if (base64Data == null) return null;
    final String cleaned = base64Data.trim();
    if (cleaned.isEmpty) return null;

    try {
      final Uint8List bytes = base64Decode(cleaned);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  /// Estimates the decoded raw byte size of a Base64 payload for UI display.
  int approxByteSize(String base64Data) {
    final String cleaned = base64Data.trim();
    if (cleaned.isEmpty) return 0;

    int padding = 0;
    if (cleaned.endsWith('==')) {
      padding = 2;
    } else if (cleaned.endsWith('=')) {
      padding = 1;
    }

    final int estimated = ((cleaned.length * 3) ~/ 4) - padding;
    return estimated < 0 ? 0 : estimated;
  }
}
