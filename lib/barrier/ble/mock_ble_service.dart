import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'barrier_auth.dart';
import 'ble_service.dart';
import 'gatt_uuids.dart';

/// Faults that can be injected into a simulated bot from the debug panel.
enum MockFault { timeout, tamper, occBlock }

/// Simulated BLE transport. Advertises `ParkinToday-Mock` plus two extra bots
/// so the admin fleet view has something to sort.
///
/// Mock PINs: user `123456`, admin `482916` (the spec's test-vector PIN).
class MockBleService implements BleService {
  MockBleService({List<MockBot>? bots, this.timeScale = 1.0})
      : bots = bots ??
            [
              MockBot(id: 'MOCK-01', name: 'ParkinToday-Mock', slot: 'A-12', timeScale: timeScale),
              MockBot(
                  id: 'MOCK-02',
                  name: 'ParkinToday-Mock-B04',
                  slot: 'B-04',
                  batteryMv: 10150,
                  baseRssi: -78,
                  timeScale: timeScale),
              MockBot(
                  id: 'MOCK-03',
                  name: 'ParkinToday-Mock-v1',
                  slot: 'C-07',
                  protocol: 1,
                  baseRssi: -66,
                  timeScale: timeScale),
            ];

  final List<MockBot> bots;

  /// Speeds the simulation up for tests (0.01 = 100x faster).
  final double timeScale;

  final _results = StreamController<List<DiscoveredBot>>.broadcast();
  Timer? _scanTimer;

  MockBot? bot(String id) => bots.where((b) => b.id == id).firstOrNull;

  @override
  String get label => 'Mock';

  @override
  bool get isMock => true;

  @override
  Future<void> ensureReady() async {}

  @override
  Stream<List<DiscoveredBot>> get scanResults => _results.stream;

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    _scanTimer?.cancel();
    var ticks = 0;
    void emit() {
      _results.add([
        for (final b in bots)
          if (!b.rebooting) DiscoveredBot(id: b.id, name: b.name, rssi: b.rssi(), isMock: true),
      ]);
    }

    Timer(const Duration(milliseconds: 300), emit);
    _scanTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      emit();
      if (++ticks >= timeout.inSeconds) t.cancel();
    });
  }

  @override
  Future<void> stopScan() async => _scanTimer?.cancel();

  @override
  Future<BleLink> connect(String deviceId, {Duration timeout = const Duration(seconds: 6)}) async {
    final b = bot(deviceId);
    if (b == null || b.rebooting) throw const BleException('Bot not in range.');
    await Future.delayed(Duration(milliseconds: (400 * timeScale).round()));
    return b.openLink();
  }
}

/// A simulated ESP32 barrier implementing the GATT protocol byte-for-byte,
/// including the HMAC check, lockout and auth timeout.
class MockBot {
  MockBot({
    required this.id,
    required this.name,
    required this.slot,
    this.protocol = 2,
    this.batteryMv = 12350,
    this.baseRssi = -58,
    this.timeScale = 1.0,
    this.userPin = '123456',
    this.adminPin = '482916',
  });

  final String id;
  String name;
  String slot;
  final int protocol;
  int batteryMv;
  final int baseRssi;
  final double timeScale;
  String userPin;
  String adminPin;

  final _rng = Random();

  // Mechanics
  bool switchUp = true;
  bool switchDown = false;
  String state = 'UP';
  int direction = 0;
  int cycles = 418;
  int timeouts = 3;
  int lastMoveMs = 1720;
  int tamperCount = 0;
  bool carPresent = false;
  int thresholdCm = 120;
  int motorTimeoutMs = 6000;
  int autoRaiseS = 0;
  double tiltDeg = 1.2;
  double tempC = 29.5;
  bool radar = false;
  String resetReason = 'POWERON';
  final DateTime _bootedAt = DateTime.now();
  DateTime _uptimeBase = DateTime.now();
  int _epochOffset = 0;
  bool rebooting = false;

  // Auth
  int _failures = 0;
  DateTime? _lockedUntil;

  // Injected faults
  bool _nextMoveTimesOut = false;

  final List<String> _log = [];
  int _seq = 0;

  Timer? _moveTimer;
  Timer? _drainTimer;
  _MockLink? _link;

  int rssi() => baseRssi + _rng.nextInt(7) - 3;

  Duration _d(int ms) => Duration(milliseconds: max(1, (ms * timeScale).round()));

  int get _now => DateTime.now().millisecondsSinceEpoch ~/ 1000 + _epochOffset;

  void _logEvent(String event, [String uid = '-']) {
    _seq++;
    _log.add('$_seq,$_now,$event,$uid');
    if (_log.length > 200) _log.removeAt(0);
  }

  String get _statusString => '$state,${switchUp ? 1 : 0},${switchDown ? 1 : 0}';

  void _setState(String s) {
    state = s;
    _link?._notify(BarrierChar.status, utf8.encode(_statusString));
  }

  BleLink openLink() {
    _link?._drop();
    final link = _MockLink(this);
    _link = link;
    _drainTimer ??= Timer.periodic(_d(1000), (_) {
      // Slow drain: ~1 mV per second at idle.
      batteryMv = max(8800, batteryMv - 1);
      tempC = 29 + _rng.nextDouble() * 2;
      radar = _rng.nextInt(10) == 0;
      tiltDeg = (tiltDeg * 0.9) + (_rng.nextDouble() - 0.5) * 0.4 + 0.12;
    });
    if (_seq == 0) {
      for (final e in ['BOOT', 'ENTRY', 'EXIT', 'ENTRY', 'TIMEOUT', 'EXIT', 'ENTRY', 'EXIT']) {
        _logEvent(e, e == 'BOOT' || e == 'TIMEOUT' ? '-' : 'U${100 + _rng.nextInt(9)}');
      }
    }
    return link;
  }

  // ---- Injected faults (debug panel) ----------------------------------

  void inject(MockFault f) {
    switch (f) {
      case MockFault.timeout:
        _nextMoveTimesOut = true;
      case MockFault.tamper:
        tamperCount++;
        tiltDeg = 17.5;
        _logEvent('TAMPER');
        _setState('TAMPER');
      case MockFault.occBlock:
        carPresent = !carPresent;
    }
  }

  // ---- GATT handlers ---------------------------------------------------

  List<int> _read(_MockLink l, BarrierChar c) {
    switch (c) {
      case BarrierChar.nonce:
        l._nonce = Uint8List.fromList(List.generate(16, (_) => _rng.nextInt(256)));
        return l._nonce!;
      case BarrierChar.status:
        return utf8.encode(_statusString);
      case BarrierChar.info:
        return utf8.encode(jsonEncode({'proto': 2, 'fw': '2.0.0-mock', 'id': name, 'slot': slot}));
      case BarrierChar.telemetry:
        l._requireAuth();
        return utf8.encode(jsonEncode(_telemetry()));
      case BarrierChar.log:
        l._requireAdmin();
        return utf8.encode('seq,epoch,event,uid\n${_log.join('\n')}');
      case BarrierChar.config:
        l._requireAdmin();
        return utf8.encode(jsonEncode(_config()));
      default:
        throw BleException('${c.name} is not readable');
    }
  }

  Map<String, dynamic> _telemetry() {
    final d1 = carPresent ? 42 + _rng.nextInt(8) : 205 + _rng.nextInt(12);
    final d2 = carPresent ? 47 + _rng.nextInt(8) : 210 + _rng.nextInt(12);
    return {
      'mv': batteryMv,
      'state': state,
      'dir': direction,
      'cycles': cycles,
      'timeouts': timeouts,
      'last_ms': lastMoveMs,
      'sw_up': switchUp ? 1 : 0,
      'sw_down': switchDown ? 1 : 0,
      'd1': d1,
      'd2': d2,
      'occ': (d1 < thresholdCm || d2 < thresholdCm) ? 1 : 0,
      'thr': thresholdCm,
      'radar': radar ? 1 : 0,
      'tilt': double.parse(tiltDeg.toStringAsFixed(1)),
      'temp': double.parse(tempC.toStringAsFixed(1)),
      'tamper': tamperCount,
      'uptime': DateTime.now().difference(_uptimeBase).inSeconds,
      'reset': resetReason,
      'fw': '2.0.0-mock',
    };
  }

  Map<String, dynamic> _config() => {
        'slot': slot,
        'name': name,
        'occ_cm': thresholdCm,
        'motor_timeout_ms': motorTimeoutMs,
        'auto_raise_s': autoRaiseS,
      };

  void _write(_MockLink l, BarrierChar c, List<int> v) {
    switch (c) {
      case BarrierChar.auth:
        _handleAuth(l, v);
      case BarrierChar.cmd:
        l._requireAuth();
        if (v.isEmpty) return;
        final cmd = BarrierCommand.fromByte(v.first);
        if (cmd != null) _handleCmd(l, cmd);
      case BarrierChar.config:
        l._requireAdmin();
        final j = jsonDecode(utf8.decode(v)) as Map<String, dynamic>;
        slot = '${j['slot'] ?? slot}';
        name = '${j['name'] ?? name}';
        thresholdCm = (j['occ_cm'] as num?)?.toInt() ?? thresholdCm;
        motorTimeoutMs = (j['motor_timeout_ms'] as num?)?.toInt() ?? motorTimeoutMs;
        autoRaiseS = (j['auto_raise_s'] as num?)?.toInt() ?? autoRaiseS;
        if (j['user_pin'] is String && (j['user_pin'] as String).isNotEmpty) userPin = j['user_pin'];
        if (j['admin_pin'] is String && (j['admin_pin'] as String).isNotEmpty) adminPin = j['admin_pin'];
        _logEvent('CONFIG', 'ADMIN');
      case BarrierChar.time:
        if (v.length >= 4) {
          final epoch = ByteData.sublistView(Uint8List.fromList(v)).getUint32(0, Endian.little);
          _epochOffset = epoch - DateTime.now().millisecondsSinceEpoch ~/ 1000;
        }
      default:
        throw BleException('${c.name} is not writable');
    }
  }

  void _handleAuth(_MockLink l, List<int> v) {
    final locked = _lockedUntil;
    if (locked != null && DateTime.now().isBefore(locked)) {
      _link?._notify(BarrierChar.status, utf8.encode('LOCKOUT,${switchUp ? 1 : 0},${switchDown ? 1 : 0}'));
      return;
    }
    final nonce = l._nonce;
    l._nonce = null; // single use
    int? role;
    List<int> answer;
    if (protocol >= 2 && v.length == 17) {
      role = v.first;
      answer = v.sublist(1);
    } else {
      answer = v;
    }
    bool ok(String pin) =>
        nonce != null && BarrierAuth.constantTimeEquals(BarrierAuth.computeAnswer(pin, nonce), answer);

    String? granted;
    if (role == BarrierRole.admin.byte || role == null) {
      if (ok(adminPin)) granted = 'ADMIN';
    }
    if (granted == null && (role == BarrierRole.user.byte || role == null || role == BarrierRole.admin.byte)) {
      if (ok(userPin)) granted = 'READY';
    }
    final sw = '${switchUp ? 1 : 0},${switchDown ? 1 : 0}';
    if (granted == null) {
      _failures++;
      _logEvent('AUTHFAIL');
      if (_failures >= 5) {
        _failures = 0;
        _lockedUntil = DateTime.now().add(_d(30000));
        _logEvent('LOCKOUT');
        l._notify(BarrierChar.status, utf8.encode('LOCKOUT,$sw'));
      } else {
        l._notify(BarrierChar.status, utf8.encode('AUTHFAIL,$sw'));
      }
      Timer(_d(300), l._drop);
      return;
    }
    _failures = 0;
    l._role = granted == 'ADMIN' ? BarrierRole.admin : BarrierRole.user;
    l._authTimer?.cancel();
    l._notify(BarrierChar.status, utf8.encode('$granted,$sw'));
  }

  void _handleCmd(_MockLink l, BarrierCommand cmd) {
    switch (cmd) {
      case BarrierCommand.lower:
        _move(down: true, uid: l._uid);
      case BarrierCommand.raise:
        if (carPresent) {
          _logEvent('OCC_BLOCK', l._uid);
          _setState('OCC_BLOCK');
          return;
        }
        _move(down: false, uid: l._uid);
      case BarrierCommand.stop:
        if (_moveTimer?.isActive ?? false) {
          _moveTimer?.cancel();
          direction = 0;
          _logEvent('STOP', l._uid);
          _setState('STOPPED');
        }
      case BarrierCommand.clearFault:
        l._requireAdmin();
        _nextMoveTimesOut = false;
        if (tiltDeg > 10) tiltDeg = 1.0;
        _setState(switchUp ? 'UP' : (switchDown ? 'DOWN' : 'STOPPED'));
      case BarrierCommand.selfTest:
        l._requireAdmin();
        _logEvent('SELFTEST', 'ADMIN');
        final startDown = switchDown;
        _move(down: !startDown, uid: 'ADMIN', then: () => _move(down: startDown, uid: 'ADMIN'));
      case BarrierCommand.ultrasonicPing:
        // Telemetry recomputes distances on the next read.
        break;
      case BarrierCommand.zeroCounters:
        l._requireAdmin();
        cycles = 0;
        timeouts = 0;
        tamperCount = 0;
        _logEvent('ZERO', 'ADMIN');
      case BarrierCommand.reboot:
        l._requireAdmin();
        _logEvent('REBOOT', 'ADMIN');
        rebooting = true;
        Timer(_d(200), () => l._drop());
        Timer(_d(3000), () {
          rebooting = false;
          resetReason = 'SW_RESET';
          _uptimeBase = DateTime.now();
          _setState(switchUp ? 'UP' : (switchDown ? 'DOWN' : 'STOPPED'));
        });
    }
  }

  void _move({required bool down, required String uid, void Function()? then}) {
    if (_moveTimer?.isActive ?? false) return;
    if ((down && switchDown) || (!down && switchUp)) {
      _setState(down ? 'DOWN' : 'UP');
      then?.call();
      return;
    }
    switchUp = false;
    switchDown = false;
    direction = down ? -1 : 1;
    _setState(down ? 'LOWERING' : 'RAISING');
    if (_nextMoveTimesOut) {
      _nextMoveTimesOut = false;
      _moveTimer = Timer(_d(motorTimeoutMs), () {
        direction = 0;
        timeouts++;
        lastMoveMs = motorTimeoutMs;
        _logEvent('TIMEOUT', uid);
        _setState('TIMEOUT');
      });
      return;
    }
    final ms = 1500 + _rng.nextInt(501); // 1.5 – 2.0 s
    _moveTimer = Timer(_d(ms), () {
      direction = 0;
      cycles++;
      lastMoveMs = ms;
      batteryMv = max(8800, batteryMv - 30);
      switchDown = down;
      switchUp = !down;
      _logEvent(down ? 'ENTRY' : 'EXIT', uid);
      _setState(down ? 'DOWN' : 'UP');
      then?.call();
    });
  }

  Duration get uptime => DateTime.now().difference(_bootedAt);
}

class _MockLink extends BleLink {
  _MockLink(this.bot) {
    // Bot drops unauthenticated links after 15 s.
    _authTimer = Timer(bot._d(15000), () {
      if (_role == null) _drop();
    });
  }

  final MockBot bot;
  final _streams = <BarrierChar, StreamController<List<int>>>{};
  final _disconnected = Completer<void>();
  Uint8List? _nonce;
  BarrierRole? _role;
  Timer? _authTimer;

  String get _uid => _role == BarrierRole.admin ? 'ADMIN' : 'U101';

  void _requireAuth() {
    if (_role == null) throw const BleException('Not authenticated');
  }

  void _requireAdmin() {
    if (_role != BarrierRole.admin) throw const BleException('Admin access required');
  }

  void _notify(BarrierChar c, List<int> v) {
    final s = _streams[c];
    if (s != null && !s.isClosed) s.add(v);
  }

  void _drop() {
    if (_disconnected.isCompleted) return;
    _authTimer?.cancel();
    _disconnected.complete();
    for (final s in _streams.values) {
      s.close();
    }
    if (identical(bot._link, this)) bot._link = null;
  }

  void _checkOpen() {
    if (_disconnected.isCompleted) throw const BleException('Disconnected');
  }

  @override
  String get deviceId => bot.id;

  @override
  String get name => bot.name;

  @override
  bool has(BarrierChar c) => bot.protocol >= 2 || !c.isV2Only;

  @override
  Future<List<int>> read(BarrierChar c) async {
    _checkOpen();
    if (!has(c)) throw BleException('${c.name} not on v1');
    await Future.delayed(bot._d(20));
    return bot._read(this, c);
  }

  @override
  Future<void> write(BarrierChar c, List<int> value) async {
    _checkOpen();
    if (!has(c)) throw BleException('${c.name} not on v1');
    await Future.delayed(bot._d(20));
    bot._write(this, c, value);
  }

  @override
  Future<Stream<List<int>>> subscribe(BarrierChar c) async {
    _checkOpen();
    return _streams.putIfAbsent(c, () => StreamController<List<int>>.broadcast()).stream;
  }

  @override
  Future<int?> readRssi() async => bot.rssi();

  @override
  Future<void> get disconnected => _disconnected.future;

  @override
  Future<void> disconnect() async => _drop();
}
