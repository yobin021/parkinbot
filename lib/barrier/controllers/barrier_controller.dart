import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ble/barrier_auth.dart';
import '../ble/ble_service.dart';
import '../ble/flutter_blue_ble_service.dart';
import '../ble/gatt_uuids.dart';
import '../ble/mock_ble_service.dart';
import '../models/barrier_models.dart';

enum LinkPhase { idle, connecting, authenticating, ready, failed }

/// A bot the user connected to before. Persisted so the fleet view can show
/// last-known battery and fault state for bots not currently in range.
class SavedBot {
  final String id;
  final String name;
  final String slot;
  final int? lastBatteryMv;
  final bool lastFault;
  final DateTime lastSeen;

  const SavedBot({
    required this.id,
    required this.name,
    required this.slot,
    this.lastBatteryMv,
    this.lastFault = false,
    required this.lastSeen,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slot': slot,
        'mv': lastBatteryMv,
        'fault': lastFault,
        'seen': lastSeen.millisecondsSinceEpoch,
      };

  factory SavedBot.fromJson(Map<String, dynamic> j) => SavedBot(
        id: j['id'],
        name: j['name'] ?? '',
        slot: j['slot'] ?? '',
        lastBatteryMv: j['mv'],
        lastFault: j['fault'] ?? false,
        lastSeen: DateTime.fromMillisecondsSinceEpoch(j['seen'] ?? 0),
      );
}

/// Owns the BLE link to one bot: handshake, status, polling, commands.
class BarrierController extends ChangeNotifier {
  BarrierController({BleService? service, bool? useMock, this.persist = true})
      : _forcedService = service {
    _useMock = useMock ?? kIsWeb; // Web defaults to mock: Web Bluetooth is limited.
    _service = service ?? (_useMock ? MockBleService() : FlutterBlueBleService());
    if (persist) _load();
  }

  final BleService? _forcedService;
  final bool persist;

  static const _kMock = 'barrier_use_mock';
  static const _kSaved = 'barrier_saved_bots';
  static const _kPinPrefix = 'barrier_pin_';

  late BleService _service;
  late bool _useMock;

  BleService get service => _service;
  bool get useMock => _useMock;
  MockBleService? get mock => _service is MockBleService ? _service as MockBleService : null;

  // Scan
  List<DiscoveredBot> _scan = [];
  StreamSubscription<List<DiscoveredBot>>? _scanSub;
  bool _scanning = false;
  List<DiscoveredBot> get scanResults => _scan;
  bool get scanning => _scanning;

  List<SavedBot> _saved = [];
  List<SavedBot> get savedBots => List.unmodifiable(_saved);

  // Link
  BleLink? _link;
  LinkPhase _phase = LinkPhase.idle;
  BarrierRole? _role;
  String? _error;
  BotInfo? _info;
  BarrierStatus _status = BarrierStatus.unknown;
  Telemetry? _telemetry;
  int? _rssi;
  final List<int> batteryHistory = [];
  StreamSubscription<List<int>>? _statusSub;
  Timer? _poll;
  int _pollTick = 0;
  bool _pollBusy = false;
  String? _notice;

  LinkPhase get phase => _phase;
  bool get connected => _phase == LinkPhase.ready;
  BarrierRole? get role => _role;
  bool get isAdmin => _role == BarrierRole.admin;
  String? get error => _error;
  BotInfo? get info => _info;
  BarrierStatus get status => _status;
  Telemetry? get telemetry => _telemetry;
  int? get rssi => _rssi;
  int get protocolVersion => _link?.protocolVersion ?? 0;
  String? get deviceId => _link?.deviceId;

  /// One-shot message for a snackbar; read with [takeNotice].
  String? takeNotice() {
    final n = _notice;
    _notice = null;
    return n;
  }

  String get slotName {
    final s = _info?.slot;
    if (s != null && s.isNotEmpty) return s;
    final saved = _saved.where((b) => b.id == _link?.deviceId).firstOrNull;
    if (saved != null && saved.slot.isNotEmpty) return saved.slot;
    return _link?.name ?? '';
  }

  /// True when the ultrasonic sensors see a car (or the bot reported OCC_BLOCK).
  bool get occupied =>
      (_telemetry?.occupied ?? false) || _status.state == BarrierState.occBlock;

  // ---------------------------------------------------------------------------

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final mockPref = p.getBool(_kMock);
    if (mockPref != null && _forcedService == null && mockPref != _useMock) {
      _useMock = mockPref;
      _service = _useMock ? MockBleService() : FlutterBlueBleService();
    }
    final raw = p.getString(_kSaved);
    if (raw != null) {
      try {
        _saved = (jsonDecode(raw) as List).map((e) => SavedBot.fromJson(e)).toList();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _persistSaved() async {
    if (!persist) return;
    final p = await SharedPreferences.getInstance();
    await p.setString(_kSaved, jsonEncode(_saved.map((e) => e.toJson()).toList()));
  }

  Future<void> setUseMock(bool v) async {
    if (v == _useMock) return;
    await disconnect();
    await stopScan();
    _useMock = v;
    _service = v ? MockBleService() : FlutterBlueBleService();
    _scan = [];
    if (persist) {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kMock, v);
    }
    notifyListeners();
  }

  /// PINs are cached per bot, only when the user ticks "Remember PIN".
  Future<String?> cachedPin(String deviceId, BarrierRole role) async {
    if (!persist) return null;
    final p = await SharedPreferences.getInstance();
    return p.getString('$_kPinPrefix${role.name}_$deviceId');
  }

  Future<void> _cachePin(String deviceId, BarrierRole role, String? pin) async {
    if (!persist) return;
    final p = await SharedPreferences.getInstance();
    final k = '$_kPinPrefix${role.name}_$deviceId';
    pin == null ? await p.remove(k) : await p.setString(k, pin);
  }

  // ---- Scan ------------------------------------------------------------------

  Future<void> startScan() async {
    _error = null;
    try {
      await _service.ensureReady();
    } on BleException catch (e) {
      _error = e.message;
      notifyListeners();
      return;
    }
    await _scanSub?.cancel();
    _scanSub = _service.scanResults.listen((r) {
      _scan = r;
      notifyListeners();
    });
    _scanning = true;
    notifyListeners();
    try {
      await _service.startScan();
    } catch (e) {
      _error = 'Scan failed: $e';
    }
    Timer(const Duration(seconds: 8), () {
      _scanning = false;
      notifyListeners();
    });
  }

  Future<void> stopScan() async {
    _scanning = false;
    try {
      await _service.stopScan();
    } catch (_) {}
    notifyListeners();
  }

  // ---- Connect + authenticate -------------------------------------------------

  /// Connects to [deviceId] and runs the HMAC handshake. Returns the granted
  /// role, or null on failure (see [error]).
  Future<BarrierRole?> connectAndAuth(
    String deviceId, {
    required String pin,
    BarrierRole role = BarrierRole.user,
    bool rememberPin = false,
  }) async {
    await disconnect();
    _error = null;
    _phase = LinkPhase.connecting;
    notifyListeners();

    try {
      await _service.ensureReady();
      final link = await _service.connect(deviceId);
      _link = link;
      _phase = LinkPhase.authenticating;
      notifyListeners();

      final statusStream = await link.subscribe(BarrierChar.status);
      final firstReply = Completer<BarrierStatus>();
      _statusSub = statusStream.listen((bytes) {
        final s = BarrierStatus.parse(utf8.decode(bytes, allowMalformed: true));
        if (!firstReply.isCompleted) {
          firstReply.complete(s);
        } else {
          _onStatus(s);
        }
      });

      final nonce = await link.read(BarrierChar.nonce);
      final payload = BarrierAuth.buildAuthPayload(
        pin: pin,
        nonce: nonce,
        protocolVersion: link.protocolVersion,
        role: role,
      );
      await link.write(BarrierChar.auth, payload);

      final reply = await firstReply.future.timeout(const Duration(seconds: 6),
          onTimeout: () => throw const BleException('The barrier did not answer the PIN check.'));

      switch (reply.state) {
        case BarrierState.ready:
          _role = BarrierRole.user;
        case BarrierState.admin:
          _role = BarrierRole.admin;
        case BarrierState.lockout:
          throw const BleException('Too many wrong PINs. The barrier is locked for 30 seconds.');
        case BarrierState.authFail:
          throw const BleException('Wrong PIN.');
        default:
          throw BleException('Unexpected reply from barrier: ${reply.raw}');
      }

      if (role == BarrierRole.admin && _role != BarrierRole.admin) {
        _notice = 'That PIN only grants driver access.';
      }

      _status = reply;
      _phase = LinkPhase.ready;
      if (rememberPin) await _cachePin(deviceId, role, pin);

      if (link.protocolVersion >= 2) {
        _info = BotInfo.tryParse(await link.read(BarrierChar.info));
        // Sync the bot's clock so log timestamps are meaningful.
        final epoch = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final t = ByteData(4)..setUint32(0, epoch, Endian.little);
        try {
          await link.write(BarrierChar.time, t.buffer.asUint8List());
        } catch (_) {}
      }
      // STATUS after auth gives the real position (auth reply is READY/ADMIN).
      try {
        _onStatus(BarrierStatus.parse(utf8.decode(await link.read(BarrierChar.status))));
      } catch (_) {}

      link.disconnected.then((_) => _onDropped(link));
      _startPolling();
      await _rememberBot(link);
      notifyListeners();
      return _role;
    } on BleException catch (e) {
      _fail(e.message);
    } on TimeoutException {
      _fail('Could not reach the barrier. Move closer and try again.');
    } catch (e) {
      _fail('Connection failed: $e');
    }
    return null;
  }

  void _fail(String msg) {
    _error = msg;
    _phase = LinkPhase.failed;
    _teardown();
    notifyListeners();
  }

  void _onDropped(BleLink link) {
    if (!identical(link, _link)) return;
    _teardown();
    _phase = LinkPhase.idle;
    _notice = 'Barrier disconnected.';
    notifyListeners();
  }

  void _teardown() {
    _poll?.cancel();
    _poll = null;
    _statusSub?.cancel();
    _statusSub = null;
    final l = _link;
    _link = null;
    _role = null;
    if (l != null) l.disconnect().catchError((_) {});
  }

  Future<void> disconnect() async {
    if (_link == null && _phase == LinkPhase.idle) return;
    _teardown();
    _phase = LinkPhase.idle;
    _info = null;
    _telemetry = null;
    _status = BarrierStatus.unknown;
    batteryHistory.clear();
    notifyListeners();
  }

  void _onStatus(BarrierStatus s) {
    // READY/ADMIN echoes carry switch bits but not a motion state; keep the
    // position-derived state instead.
    if (s.state == BarrierState.ready || s.state == BarrierState.admin) {
      s = BarrierStatus.parse(
          '${s.upSwitch ? 'UP' : s.downSwitch ? 'DOWN' : 'STOPPED'},${s.upSwitch ? 1 : 0},${s.downSwitch ? 1 : 0}');
    }
    _status = s;
    if (s.state == BarrierState.occBlock) {
      _notice = 'A car is in the slot, so the barrier will not raise.';
    } else if (s.state == BarrierState.timeout) {
      _notice = 'Motor timed out before reaching the limit switch.';
    } else if (s.state == BarrierState.tamper) {
      _notice = 'Tamper detected on this barrier.';
    }
    notifyListeners();
  }

  Future<void> _rememberBot(BleLink link) async {
    _saved.removeWhere((b) => b.id == link.deviceId);
    _saved.insert(
        0,
        SavedBot(
          id: link.deviceId,
          name: _info?.id.isNotEmpty == true ? _info!.id : link.name,
          slot: _info?.slot ?? '',
          lastBatteryMv: _telemetry?.batteryMv,
          lastFault: _status.state.isFault,
          lastSeen: DateTime.now(),
        ));
    await _persistSaved();
  }

  // ---- Polling -----------------------------------------------------------------

  void _startPolling() {
    _poll?.cancel();
    _pollTick = 0;
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _pollOnce());
    _pollOnce();
  }

  /// Admin: telemetry every second. Driver: every 3 s (battery + occupancy for
  /// the raise interlock). RSSI every 2 s.
  Future<void> _pollOnce() async {
    final link = _link;
    if (link == null || _pollBusy) return;
    _pollBusy = true;
    try {
      final tick = _pollTick++;
      if (link.protocolVersion >= 2 && (isAdmin || tick % 3 == 0)) {
        await refreshTelemetry();
      }
      if (tick % 2 == 0) _rssi = await link.readRssi();
      notifyListeners();
    } catch (_) {
      // A missed poll is not fatal; the drop handler covers real disconnects.
    } finally {
      _pollBusy = false;
    }
  }

  Future<Telemetry?> refreshTelemetry() async {
    final link = _link;
    if (link == null || !link.has(BarrierChar.telemetry)) return null;
    final t = Telemetry.tryParse(await link.read(BarrierChar.telemetry));
    if (t != null) {
      _telemetry = t;
      if (t.batteryMv != null) {
        batteryHistory.add(t.batteryMv!);
        if (batteryHistory.length > 300) batteryHistory.removeAt(0);
      }
    }
    return t;
  }

  // ---- Commands -----------------------------------------------------------------

  Future<bool> _send(BarrierCommand c) async {
    final link = _link;
    if (link == null) {
      _notice = 'Not connected.';
      notifyListeners();
      return false;
    }
    try {
      await link.write(BarrierChar.cmd, [c.byte]);
      return true;
    } catch (e) {
      _notice = 'Command failed: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> lower() => _send(BarrierCommand.lower);

  /// Raise with the occupancy interlock: never sends `R` while a car is seen.
  Future<bool> raise() async {
    if (_link?.has(BarrierChar.telemetry) ?? false) {
      try {
        await refreshTelemetry();
      } catch (_) {}
    }
    if (occupied) {
      _notice = 'A car is detected in the slot. Raising is blocked to protect the vehicle.';
      notifyListeners();
      return false;
    }
    return _send(BarrierCommand.raise);
  }

  /// Admin-only: skip the app-side occupancy check. The firmware still applies
  /// its own OCC_BLOCK guard.
  Future<bool> emergencyRaiseOverride() async {
    if (!isAdmin) return false;
    return _send(BarrierCommand.raise);
  }

  Future<bool> stop() => _send(BarrierCommand.stop);
  Future<bool> clearFault() => _send(BarrierCommand.clearFault);
  Future<bool> selfTest() => _send(BarrierCommand.selfTest);
  Future<bool> zeroCounters() => _send(BarrierCommand.zeroCounters);
  Future<bool> reboot() => _send(BarrierCommand.reboot);

  Future<void> pingUltrasonic() async {
    if (await _send(BarrierCommand.ultrasonicPing)) {
      await Future.delayed(const Duration(milliseconds: 150));
      try {
        await refreshTelemetry();
      } catch (_) {}
      notifyListeners();
    }
  }

  // ---- Logs + config (v2, admin) ---------------------------------------------------

  Future<List<LogEntry>> fetchLogs() async {
    final link = _link;
    if (link == null || !link.has(BarrierChar.log)) {
      throw const BleException('Event logs need v2 firmware.');
    }
    return LogEntry.parseCsv(utf8.decode(await link.read(BarrierChar.log), allowMalformed: true));
  }

  Future<Map<String, dynamic>> readConfig() async {
    final link = _link;
    if (link == null || !link.has(BarrierChar.config)) {
      throw const BleException('Configuration needs v2 firmware.');
    }
    final j = jsonDecode(utf8.decode(await link.read(BarrierChar.config)));
    return Map<String, dynamic>.from(j as Map);
  }

  Future<void> writeConfig(Map<String, dynamic> cfg) async {
    final link = _link;
    if (link == null) throw const BleException('Not connected.');
    await link.write(BarrierChar.config, utf8.encode(jsonEncode(cfg)));
    if (link.has(BarrierChar.info)) {
      _info = BotInfo.tryParse(await link.read(BarrierChar.info)) ?? _info;
    }
    await _rememberBot(link);
    notifyListeners();
  }

  @override
  void dispose() {
    _teardown();
    _scanSub?.cancel();
    super.dispose();
  }
}
