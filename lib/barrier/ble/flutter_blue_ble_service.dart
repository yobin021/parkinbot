import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import 'ble_service.dart';
import 'gatt_uuids.dart';

/// Real BLE transport backed by flutter_blue_plus.
class FlutterBlueBleService implements BleService {
  final _results = StreamController<List<DiscoveredBot>>.broadcast();
  StreamSubscription<List<ScanResult>>? _scanSub;

  @override
  String get label => 'Bluetooth';

  @override
  bool get isMock => false;

  @override
  Stream<List<DiscoveredBot>> get scanResults => _results.stream;

  @override
  Future<void> ensureReady() async {
    if (!await FlutterBluePlus.isSupported) {
      throw const BleException('Bluetooth LE is not supported on this device.');
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Android 12+ uses BLUETOOTH_SCAN / BLUETOOTH_CONNECT. Android 11 and
      // below need location for scanning. permission_handler maps these to
      // no-ops on versions where they don't apply.
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
      final scan = statuses[Permission.bluetoothScan];
      final connect = statuses[Permission.bluetoothConnect];
      final loc = statuses[Permission.locationWhenInUse];
      final modernOk = (scan?.isGranted ?? false) && (connect?.isGranted ?? false);
      final legacyOk = loc?.isGranted ?? false;
      if (!modernOk && !legacyOk) {
        final permanentlyDenied = [scan, connect, loc].any((s) => s?.isPermanentlyDenied ?? false);
        throw BleException(permanentlyDenied
            ? 'Bluetooth permission is blocked. Enable "Nearby devices" for ParkinToday in system settings.'
            : 'Bluetooth permission is needed to find your slot barrier.');
      }
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {/* user declined, checked below */}
      }
    }

    if (!kIsWeb) {
      final state = await FlutterBluePlus.adapterState
          .where((s) => s != BluetoothAdapterState.unknown)
          .first
          .timeout(const Duration(seconds: 3), onTimeout: () => FlutterBluePlus.adapterStateNow);
      if (state == BluetoothAdapterState.unauthorized) {
        throw const BleException('Bluetooth access is not allowed for ParkinToday. Enable it in Settings.');
      }
      if (state != BluetoothAdapterState.on) {
        throw const BleException('Bluetooth is turned off. Turn it on to reach your slot barrier.');
      }
    }
  }

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    await _scanSub?.cancel();
    _scanSub = FlutterBluePlus.onScanResults.listen((list) {
      final bots = <DiscoveredBot>[];
      for (final r in list) {
        final name = r.advertisementData.advName.isNotEmpty
            ? r.advertisementData.advName
            : r.device.platformName;
        bots.add(DiscoveredBot(
          id: r.device.remoteId.str,
          name: name.isEmpty ? r.device.remoteId.str : name,
          rssi: r.rssi,
        ));
      }
      _results.add(bots);
    });
    await FlutterBluePlus.startScan(
      withServices: [Guid(BarrierGatt.service)],
      timeout: timeout,
      // Web Bluetooth only grants access to services listed up front.
      webOptionalServices: [Guid(BarrierGatt.service)],
    );
  }

  @override
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  @override
  Future<BleLink> connect(String deviceId, {Duration timeout = const Duration(seconds: 6)}) async {
    final device = BluetoothDevice.fromId(deviceId);
    await FlutterBluePlus.stopScan();
    await device.connect(timeout: timeout);
    try {
      final services = await device.discoverServices();
      final svc = services.where((s) => s.uuid == Guid(BarrierGatt.service)).firstOrNull;
      if (svc == null) {
        throw const BleException('This device is not a ParkinToday barrier (service not found).');
      }
      final chars = <BarrierChar, BluetoothCharacteristic>{};
      for (final c in BarrierChar.values) {
        final match = svc.characteristics.where((x) => x.uuid == Guid(c.uuid)).firstOrNull;
        if (match != null) chars[c] = match;
      }
      for (final required in [BarrierChar.nonce, BarrierChar.auth, BarrierChar.cmd, BarrierChar.status]) {
        if (!chars.containsKey(required)) {
          throw BleException('Barrier firmware is missing the ${required.name.toUpperCase()} characteristic.');
        }
      }
      return _FbpLink(device, chars);
    } catch (_) {
      await device.disconnect();
      rethrow;
    }
  }
}

class _FbpLink extends BleLink {
  final BluetoothDevice _device;
  final Map<BarrierChar, BluetoothCharacteristic> _chars;
  final _notifyEnabled = <BarrierChar>{};
  final _disconnected = Completer<void>();
  late final StreamSubscription<BluetoothConnectionState> _connSub;

  _FbpLink(this._device, this._chars) {
    _connSub = _device.connectionState.listen((s) {
      if (s == BluetoothConnectionState.disconnected && !_disconnected.isCompleted) {
        _disconnected.complete();
        _connSub.cancel();
      }
    });
  }

  BluetoothCharacteristic _c(BarrierChar c) {
    final ch = _chars[c];
    if (ch == null) throw BleException('${c.name.toUpperCase()} is not available on this firmware.');
    return ch;
  }

  @override
  String get deviceId => _device.remoteId.str;

  @override
  String get name => _device.advName.isNotEmpty ? _device.advName : _device.platformName;

  @override
  bool has(BarrierChar c) => _chars.containsKey(c);

  @override
  Future<List<int>> read(BarrierChar c) => _c(c).read();

  @override
  Future<void> write(BarrierChar c, List<int> value) {
    final ch = _c(c);
    // CONFIG JSON can exceed one MTU, so allow a long (prepared) write.
    return ch.write(value, allowLongWrite: c == BarrierChar.config);
  }

  @override
  Future<Stream<List<int>>> subscribe(BarrierChar c) async {
    final ch = _c(c);
    if (_notifyEnabled.add(c)) await ch.setNotifyValue(true);
    return ch.onValueReceived;
  }

  @override
  Future<int?> readRssi() async {
    try {
      return await _device.readRssi();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> get disconnected => _disconnected.future;

  @override
  Future<void> disconnect() async {
    await _device.disconnect();
  }
}
