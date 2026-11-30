import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

class QrImageDecoder {
  static final DecodeHints _hints = DecodeHints()
    ..put(DecodeHintType.tryHarder, true);

  /// Decodes QR code from an image file's bytes (from Gallery) using multi-pass scaling & cropping
  static String? decodeFromImageBytes(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    // Pass 1: Full image resized to max 1400px (HybridBinarizer)
    final p1 = _resizeMax(decoded, 1400);
    final r1 = _tryDecodeImage(p1, useGlobal: false);
    if (r1 != null) return r1;

    // Pass 2: Full image resized to max 900px (GlobalHistogramBinarizer for shadows)
    final p2 = _resizeMax(decoded, 900);
    final r2 = _tryDecodeImage(p2, useGlobal: true);
    if (r2 != null) return r2;

    // Pass 3: High-contrast grayscale boost
    final gray = img.grayscale(img.Image.from(p2));
    final boosted = img.contrast(gray, contrast: 155);
    final r3 = _tryDecodeImage(boosted, useGlobal: false) ??
        _tryDecodeImage(boosted, useGlobal: true);
    if (r3 != null) return r3;

    // Pass 4: Crop bottom half, top half, and center (where receipt QRs are located)
    final w = p1.width;
    final h = p1.height;
    final crops = <img.Image>[
      img.copyCrop(p1, x: 0, y: h ~/ 2, width: w, height: h - (h ~/ 2)),
      img.copyCrop(p1, x: 0, y: 0, width: w, height: h ~/ 2),
      img.copyCrop(p1, x: w ~/ 6, y: h ~/ 4, width: (w * 2) ~/ 3, height: h ~/ 2),
    ];

    for (final crop in crops) {
      final rc = _tryDecodeImage(crop, useGlobal: false) ??
          _tryDecodeImage(crop, useGlobal: true);
      if (rc != null) return rc;
    }

    return null;
  }

  /// Decodes QR code directly from Android CameraImage Y-plane (luminance)
  static String? decodeFromYPlane({
    required Uint8List yBytes,
    required int width,
    required int height,
    required int bytesPerRow,
  }) {
    try {
      // Crop center 70% square for fast, high-accuracy scanning
      final size = (width < height ? width : height) * 7 ~/ 10;
      final startX = (width - size) ~/ 2;
      final startY = (height - size) ~/ 2;

      final pixels = Int32List(size * size);
      int outIdx = 0;
      for (int y = startY; y < startY + size; y++) {
        final rowOffset = y * bytesPerRow;
        for (int x = startX; x < startX + size; x++) {
          final lum = yBytes[rowOffset + x] & 0xFF;
          pixels[outIdx++] = (0xFF << 24) | (lum << 16) | (lum << 8) | lum;
        }
      }

      final source = RGBLuminanceSource(size, size, pixels);
      final bitmap = BinaryBitmap(HybridBinarizer(source));
      final result = QRCodeReader().decode(bitmap, _hints);
      return result.text;
    } catch (_) {
      return null;
    }
  }

  static img.Image _resizeMax(img.Image src, int maxSide) {
    if (src.width <= maxSide && src.height <= maxSide) return src;
    if (src.width >= src.height) {
      return img.copyResize(src, width: maxSide, interpolation: img.Interpolation.linear);
    } else {
      return img.copyResize(src, height: maxSide, interpolation: img.Interpolation.linear);
    }
  }

  static String? _tryDecodeImage(img.Image image, {required bool useGlobal}) {
    try {
      final w = image.width;
      final h = image.height;
      final pixels = Int32List(w * h);
      int idx = 0;
      for (final pixel in image) {
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        pixels[idx++] = (0xFF << 24) | (r << 16) | (g << 8) | b;
      }
      final source = RGBLuminanceSource(w, h, pixels);
      final binarizer =
          useGlobal ? GlobalHistogramBinarizer(source) : HybridBinarizer(source);
      final bitmap = BinaryBitmap(binarizer);
      final result = QRCodeReader().decode(bitmap, _hints);
      return result.text;
    } catch (_) {
      return null;
    }
  }
}
