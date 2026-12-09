import 'dart:async';

import 'gatt_uuids.dart';

/// One bot seen during a scan.
class DiscoveredBot {
  final String id;
  final String name;
  final int rssi;
  final bool isMock;

  const DiscoveredBot({
    required this.id,
    required this.name,
    required this.rssi,
    this.isMock = false,
  });
}

class BleException implements Exception {
  final String message;
  const BleException(this.message);
  @override
  String toString() => message;
}

/// Transport abstraction so the app can run against real hardware
/// ([FlutterBlueBleService]) or the simulator ([MockBleService]).
abstract class BleService {
  /// Human readable label, shown in the UI.
  String get label;

  bool get isMock;

  /// Make sure Bluetooth is on and the runtime permissions are granted.
  /// Throws [BleException] with a user-facing message otherwise.
  Future<void> ensureReady();

  /// Latest scan results, replaced on every update.
  Stream<List<DiscoveredBot>> get scanResults;

  Future<void> startScan({Duration timeout = const Duration(seconds: 8)});
  Future<void> stopScan();

  Future<BleLink> connect(String deviceId, {Duration timeout = const Duration(seconds: 6)});
}

/// An open GATT connection to one bot, already service-discovered.
abstract class BleLink {
  String get deviceId;
  String get name;

  /// Whether the bot exposes this characteristic (v2-only ones are absent on v1).
  bool has(BarrierChar c);

  /// 2 when INFO is present, otherwise 1.
  int get protocolVersion => has(BarrierChar.info) ? 2 : 1;

  Future<List<int>> read(BarrierChar c);
  Future<void> write(BarrierChar c, List<int> value);

  /// Enables notifications for [c] and returns the value stream. Await it
  /// before writing AUTH so the first STATUS reply is not missed.
  Future<Stream<List<int>>> subscribe(BarrierChar c);

  Future<int?> readRssi();

  /// Emits once when the link drops (bot timeout, reboot, out of range).
  Future<void> get disconnected;

  Future<void> disconnect();
}
