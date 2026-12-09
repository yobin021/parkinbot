import 'dart:convert';

/// Barrier states reported on the STATUS characteristic (`STATE,up,down`).
enum BarrierState {
  ready,
  admin,
  up,
  down,
  lowering,
  raising,
  stopped,
  authFail,
  lockout,
  occBlock,
  timeout,
  faultStall,
  tamper,
  fault,
  unknown;

  static BarrierState parse(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'READY':
        return BarrierState.ready;
      case 'ADMIN':
        return BarrierState.admin;
      case 'UP':
        return BarrierState.up;
      case 'DOWN':
        return BarrierState.down;
      case 'LOWERING':
        return BarrierState.lowering;
      case 'RAISING':
        return BarrierState.raising;
      case 'STOPPED':
      case 'STOP':
        return BarrierState.stopped;
      case 'AUTHFAIL':
        return BarrierState.authFail;
      case 'LOCKOUT':
        return BarrierState.lockout;
      case 'OCC_BLOCK':
        return BarrierState.occBlock;
      case 'TIMEOUT':
        return BarrierState.timeout;
      case 'FAULT_STALL':
        return BarrierState.faultStall;
      case 'TAMPER':
        return BarrierState.tamper;
      case 'FAULT':
        return BarrierState.fault;
      default:
        return BarrierState.unknown;
    }
  }

  bool get isMoving => this == lowering || this == raising;

  bool get isFault => this == timeout || this == faultStall || this == fault || this == tamper;
}

/// Physical barrier position derived from the two limit switches.
enum BarrierPosition { up, down, between, wiringFault }

class BarrierStatus {
  final String raw;
  final BarrierState state;
  final bool upSwitch;
  final bool downSwitch;

  const BarrierStatus({
    required this.raw,
    required this.state,
    required this.upSwitch,
    required this.downSwitch,
  });

  static const unknown = BarrierStatus(
      raw: '', state: BarrierState.unknown, upSwitch: false, downSwitch: false);

  factory BarrierStatus.parse(String raw) {
    final parts = raw.trim().split(',');
    bool flag(int i) => parts.length > i && parts[i].trim() == '1';
    return BarrierStatus(
      raw: raw.trim(),
      state: BarrierState.parse(parts.isEmpty ? '' : parts[0]),
      upSwitch: flag(1),
      downSwitch: flag(2),
    );
  }

  String get stateName => raw.split(',').first;

  BarrierPosition get position {
    if (upSwitch && downSwitch) return BarrierPosition.wiringFault;
    if (upSwitch) return BarrierPosition.up;
    if (downSwitch) return BarrierPosition.down;
    return BarrierPosition.between;
  }

  bool get isMoving => state.isMoving;
}

/// INFO characteristic (v2): `{"proto":2,"fw":"2.0.0","id":"ParkinToday-01","slot":"A-12"}`.
class BotInfo {
  final int proto;
  final String fw;
  final String id;
  final String slot;

  const BotInfo({required this.proto, required this.fw, required this.id, required this.slot});

  factory BotInfo.fromJson(Map<String, dynamic> j) => BotInfo(
        proto: _asInt(j['proto']) ?? 2,
        fw: '${j['fw'] ?? '?'}',
        id: '${j['id'] ?? ''}',
        slot: '${j['slot'] ?? ''}',
      );

  static BotInfo? tryParse(List<int> bytes) {
    try {
      final j = jsonDecode(utf8.decode(bytes, allowMalformed: true));
      return j is Map<String, dynamic> ? BotInfo.fromJson(j) : null;
    } catch (_) {
      return null;
    }
  }
}

/// 3S Li-ion helpers. Curve: 12.6 V = 100 %, 11.1 V = 40 %, 9.9 V = 5 %, 9.0 V = 0 %.
enum BatteryLevel { good, low, replace, unknown }

class Battery {
  Battery._();

  static const int warnMv = 10500;
  static const int alertMv = 9900;

  static const List<List<double>> _curve = [
    [9.0, 0],
    [9.9, 5],
    [11.1, 40],
    [12.6, 100],
  ];

  static double percent(int mv) {
    final v = mv / 1000.0;
    if (v <= _curve.first[0]) return 0;
    if (v >= _curve.last[0]) return 100;
    for (var i = 1; i < _curve.length; i++) {
      final lo = _curve[i - 1], hi = _curve[i];
      if (v <= hi[0]) {
        final t = (v - lo[0]) / (hi[0] - lo[0]);
        return lo[1] + t * (hi[1] - lo[1]);
      }
    }
    return 100;
  }

  static BatteryLevel level(int? mv) {
    if (mv == null || mv <= 0) return BatteryLevel.unknown;
    if (mv < alertMv) return BatteryLevel.replace;
    if (mv < warnMv) return BatteryLevel.low;
    return BatteryLevel.good;
  }
}

/// TELEMETRY snapshot (v2, 1 Hz).
///
/// The firmware JSON keys this app expects (short and long names both accepted):
/// ```json
/// {"mv":11850,"state":"UP","dir":0,"cycles":120,"timeouts":2,"last_ms":1650,
///  "sw_up":1,"sw_down":0,"d1":212,"d2":208,"occ":0,"thr":120,
///  "radar":0,"tilt":2.1,"temp":31.5,"tamper":0,"uptime":12345,"reset":"POWERON",
///  "fw":"2.0.0"}
/// ```
class Telemetry {
  final int? batteryMv;
  final String state;
  final int direction; // -1 lowering, 0 idle, 1 raising
  final int cycles;
  final int timeouts;
  final int lastMoveMs;
  final bool switchUp;
  final bool switchDown;
  final int d1;
  final int d2;
  final bool occupied;
  final int thresholdCm;
  final bool radar;
  final double tiltDeg;
  final double tempC;
  final int tamperCount;
  final int uptimeS;
  final String resetReason;
  final String fw;
  final DateTime receivedAt;

  const Telemetry({
    this.batteryMv,
    this.state = '',
    this.direction = 0,
    this.cycles = 0,
    this.timeouts = 0,
    this.lastMoveMs = 0,
    this.switchUp = false,
    this.switchDown = false,
    this.d1 = 0,
    this.d2 = 0,
    this.occupied = false,
    this.thresholdCm = 120,
    this.radar = false,
    this.tiltDeg = 0,
    this.tempC = 0,
    this.tamperCount = 0,
    this.uptimeS = 0,
    this.resetReason = '',
    this.fw = '',
    required this.receivedAt,
  });

  bool get wiringShort => switchUp && switchDown;
  bool get tiltAlert => tiltDeg.abs() > 10;
  bool get brownout => resetReason.toUpperCase().contains('BROWNOUT');
  BatteryLevel get batteryLevel => Battery.level(batteryMv);

  factory Telemetry.fromJson(Map<String, dynamic> j, {DateTime? at}) {
    dynamic pick(List<String> keys) {
      for (final k in keys) {
        if (j.containsKey(k)) return j[k];
      }
      return null;
    }

    bool b(List<String> k) {
      final v = pick(k);
      return v == true || v == 1 || v == '1';
    }

    return Telemetry(
      batteryMv: _asInt(pick(['mv', 'batt_mv', 'battery_mv', 'vbat'])),
      state: '${pick(['state', 'st']) ?? ''}',
      direction: _asInt(pick(['dir', 'direction'])) ?? 0,
      cycles: _asInt(pick(['cycles', 'cyc'])) ?? 0,
      timeouts: _asInt(pick(['timeouts', 'to'])) ?? 0,
      lastMoveMs: _asInt(pick(['last_ms', 'move_ms', 'mvms'])) ?? 0,
      switchUp: b(['sw_up', 'lu', 'lim_up']),
      switchDown: b(['sw_down', 'ld', 'lim_down']),
      d1: _asInt(pick(['d1'])) ?? 0,
      d2: _asInt(pick(['d2'])) ?? 0,
      occupied: b(['occ', 'occupied']),
      thresholdCm: _asInt(pick(['thr', 'occ_cm', 'threshold'])) ?? 120,
      radar: b(['radar', 'rad', 'motion']),
      tiltDeg: _asDouble(pick(['tilt', 'tilt_deg'])) ?? 0,
      tempC: _asDouble(pick(['temp', 't'])) ?? 0,
      tamperCount: _asInt(pick(['tamper', 'tmp', 'tamper_count'])) ?? 0,
      uptimeS: _asInt(pick(['uptime', 'up_s'])) ?? 0,
      resetReason: '${pick(['reset', 'rst', 'reset_reason']) ?? ''}',
      fw: '${pick(['fw']) ?? ''}',
      receivedAt: at ?? DateTime.now(),
    );
  }

  static Telemetry? tryParse(List<int> bytes) {
    try {
      final j = jsonDecode(utf8.decode(bytes, allowMalformed: true));
      return j is Map<String, dynamic> ? Telemetry.fromJson(j) : null;
    } catch (_) {
      return null;
    }
  }
}

/// One row of the LOG characteristic CSV (`seq,epoch,event,uid`).
class LogEntry {
  final int seq;
  final int epoch;
  final String event;
  final String uid;

  const LogEntry({required this.seq, required this.epoch, required this.event, required this.uid});

  DateTime? get time =>
      epoch > 0 ? DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true).toLocal() : null;

  static List<LogEntry> parseCsv(String csv) {
    final out = <LogEntry>[];
    for (final line in const LineSplitter().convert(csv)) {
      final p = line.split(',');
      if (p.length < 3) continue;
      final seq = int.tryParse(p[0].trim());
      if (seq == null) continue; // header or junk
      out.add(LogEntry(
        seq: seq,
        epoch: int.tryParse(p[1].trim()) ?? 0,
        event: p[2].trim().toUpperCase(),
        uid: p.length > 3 ? p.sublist(3).join(',').trim() : '',
      ));
    }
    out.sort((a, b) => b.seq.compareTo(a.seq));
    return out;
  }

  static String toCsv(Iterable<LogEntry> rows) {
    final sb = StringBuffer('seq,epoch,event,uid\n');
    for (final r in rows) {
      sb.writeln('${r.seq},${r.epoch},${r.event},${r.uid}');
    }
    return sb.toString();
  }
}

int? _asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round();
  return null;
}

double? _asDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}
