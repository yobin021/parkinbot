import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Role byte prefixed to the AUTH payload on v2 firmware.
enum BarrierRole {
  user(0x01),
  admin(0x02);

  const BarrierRole(this.byte);
  final int byte;
}

/// Challenge-response helper for the barrier handshake.
///
/// answer = HMAC-SHA256(key: UTF8(PIN), message: NONCE)[0..15]
class BarrierAuth {
  BarrierAuth._();

  static const int nonceLength = 16;
  static const int answerLength = 16;

  /// First 16 bytes of HMAC-SHA256(UTF8(pin), nonce).
  static Uint8List computeAnswer(String pin, List<int> nonce) {
    if (nonce.length != nonceLength) {
      throw ArgumentError.value(nonce.length, 'nonce', 'NONCE must be $nonceLength bytes');
    }
    final digest = Hmac(sha256, utf8.encode(pin)).convert(nonce);
    return Uint8List.fromList(digest.bytes.sublist(0, answerLength));
  }

  /// Bytes to write to the AUTH characteristic.
  ///
  /// v1: the 16-byte answer. v2: role byte followed by the 16-byte answer.
  static Uint8List buildAuthPayload({
    required String pin,
    required List<int> nonce,
    required int protocolVersion,
    BarrierRole role = BarrierRole.user,
  }) {
    final answer = computeAnswer(pin, nonce);
    if (protocolVersion < 2) return answer;
    return Uint8List.fromList([role.byte, ...answer]);
  }

  static String toHex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  /// Constant-time comparison (used by the mock bot to verify answers).
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
