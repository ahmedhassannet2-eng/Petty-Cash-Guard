import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class ZatcaQrData {
  final String sellerName;
  final String vatNumber;
  final String timestamp;
  final double totalAmount;
  final double vatAmount;
  final String rawQr;
  final String fingerprint;

  ZatcaQrData({
    required this.sellerName,
    required this.vatNumber,
    required this.timestamp,
    required this.totalAmount,
    required this.vatAmount,
    required this.rawQr,
    required this.fingerprint,
  });
}

class ZatcaQrParser {
  static String generateFingerprint(String input) {
    return sha256.convert(utf8.encode(input.trim())).toString();
  }

  static String generateManualFingerprint({
    required String vatNumber,
    required String invoiceNumber,
    required double totalAmount,
  }) {
    final key =
        'MANUAL|${vatNumber.trim()}|${invoiceNumber.trim().toUpperCase()}|${totalAmount.toStringAsFixed(2)}';
    return sha256.convert(utf8.encode(key)).toString();
  }

  static ZatcaQrData? parse(String rawQr) {
    try {
      final clean = rawQr.trim();
      final Uint8List bytes = base64Decode(clean);
      int index = 0;
      final Map<int, String> tags = {};

      while (index + 2 <= bytes.length) {
        final int tag = bytes[index];
        final int length = bytes[index + 1];
        index += 2;
        if (index + length > bytes.length) break;
        final valueBytes = bytes.sublist(index, index + length);
        index += length;
        if (tag >= 1 && tag <= 5) {
          tags[tag] = utf8.decode(valueBytes, allowMalformed: true);
        }
      }

      if (!tags.containsKey(1) && !tags.containsKey(2)) return null;

      return ZatcaQrData(
        sellerName: tags[1] ?? '',
        vatNumber: tags[2] ?? '',
        timestamp: tags[3] ?? '',
        totalAmount: double.tryParse(tags[4] ?? '0') ?? 0.0,
        vatAmount: double.tryParse(tags[5] ?? '0') ?? 0.0,
        rawQr: clean,
        fingerprint: generateFingerprint(clean),
      );
    } catch (_) {
      return null;
    }
  }
}
