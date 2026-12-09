/// GATT layout of the ParkinToday slot barrier bot (ESP32).
///
/// All characteristics share the base UUID `7a5eXXXX-1c2b-4f6a-9d1e-5b8c3a2f4e10`.
/// v1 firmware exposes only NONCE / AUTH / CMD / STATUS. v2 adds INFO,
/// TELEMETRY, LOG, CONFIG and TIME.
library;

enum BarrierChar {
  nonce('0002'),
  auth('0003'),
  cmd('0004'),
  status('0005'),
  info('0006'),
  telemetry('0007'),
  log('0008'),
  config('0009'),
  time('000a');

  const BarrierChar(this.shortId);
  final String shortId;

  String get uuid => BarrierGatt.uuidFor(shortId);

  /// Characteristics only present on v2 firmware.
  bool get isV2Only => index >= BarrierChar.info.index;
}

class BarrierGatt {
  BarrierGatt._();

  static const String _prefix = '7a5e';
  static const String _suffix = '-1c2b-4f6a-9d1e-5b8c3a2f4e10';

  static String uuidFor(String shortId) => '$_prefix$shortId$_suffix';

  static final String service = uuidFor('0001');

  /// Advertised name prefix used to recognise bots during a scan.
  static const String namePrefix = 'ParkinToday';
}

/// Single-byte ASCII commands written to the CMD characteristic.
enum BarrierCommand {
  lower('L'),
  raise('R'),
  stop('S'),
  clearFault('C'),
  selfTest('T'),
  ultrasonicPing('U'),
  zeroCounters('Z'),
  reboot('B');

  const BarrierCommand(this.code);
  final String code;

  int get byte => code.codeUnitAt(0);

  static BarrierCommand? fromByte(int b) {
    for (final c in values) {
      if (c.byte == b) return c;
    }
    return null;
  }
}
