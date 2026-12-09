import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../ble/mock_ble_service.dart';
import '../controllers/barrier_controller.dart';
import '../models/barrier_models.dart';
import '../theme/barrier_theme.dart';

// ---------------------------------------------------------------------------
// Animated barrier

/// The parking bay seen from the driver's seat: dark concrete, painted bay
/// lines, the slot number stencilled on the floor, and the barrier hoop that
/// folds flat (DOWN) or stands upright (UP). The hoop animates while
/// LOWERING / RAISING and settles on the limit-switch position.
class BarrierIllustration extends StatefulWidget {
  const BarrierIllustration({super.key, required this.status, this.height = 200, this.slot = '', this.compact = false});
  final BarrierStatus status;
  final double height;
  final String slot;

  /// Compact drops the floor stencil (used in the admin header).
  final bool compact;

  @override
  State<BarrierIllustration> createState() => _BarrierIllustrationState();
}

class _BarrierIllustrationState extends State<BarrierIllustration> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    value: _target(widget.status) ?? 1,
  );

  /// 1 = upright (UP), 0 = flat (DOWN).
  double? _target(BarrierStatus s) {
    switch (s.state) {
      case BarrierState.lowering:
        return 0;
      case BarrierState.raising:
        return 1;
      default:
        switch (s.position) {
          case BarrierPosition.up:
            return 1;
          case BarrierPosition.down:
            return 0;
          default:
            return null; // stay where we are
        }
    }
  }

  @override
  void didUpdateWidget(BarrierIllustration old) {
    super.didUpdateWidget(old);
    final t = _target(widget.status);
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (t == null) {
      _c.stop();
    } else if (widget.status.isMoving && !reduce) {
      _c.animateTo(t, duration: const Duration(milliseconds: 1800), curve: Curves.easeInOut);
    } else {
      _c.animateTo(t, duration: const Duration(milliseconds: 200));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.status;
    return Semantics(
      label: 'Barrier ${statusLabel(s)}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.compact ? 12 : 20),
        child: SizedBox(
          height: widget.height,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(
              painter: _BayPainter(
                t: _c.value,
                hoop: statusColor(s),
                slot: widget.compact ? '' : widget.slot,
                moving: s.isMoving,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

class _BayPainter extends CustomPainter {
  _BayPainter({required this.t, required this.hoop, required this.slot, required this.moving});
  final double t;
  final Color hoop;
  final String slot;
  final bool moving;

  static const _concrete = BarrierColors.ink;
  static const _paint = Color(0xFFDDE3E6);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _concrete);

    // Perspective bay: two painted side lines converging toward the back wall.
    final horizon = h * 0.18;
    final backL = w * 0.30, backR = w * 0.70;
    final line = Paint()
      ..color = _paint.withValues(alpha: 0.9)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.04, h), Offset(backL, horizon), line);
    canvas.drawLine(Offset(w * 0.96, h), Offset(backR, horizon), line);
    canvas.drawLine(Offset(backL, horizon), Offset(backR, horizon), line..strokeWidth = 3);

    // Stencilled slot number on the floor, squashed by perspective.
    if (slot.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: slot,
          style: GoogleFonts.spaceGrotesk(
            fontSize: h * 0.28,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
            color: _paint.withValues(alpha: 0.16),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w);
      canvas.save();
      canvas.translate(w / 2, h * 1.02);
      canvas.scale(1.0, 0.55);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height));
      canvas.restore();
    }

    // Barrier base, mid-bay.
    final cx = w / 2;
    final baseY = h * 0.66;
    final baseW = math.min(150.0, w * 0.42);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, baseY), width: baseW, height: 14), const Radius.circular(4)),
      Paint()..color = const Color(0xFF3A4249),
    );

    // Hoop: a U-frame hinged on the base. Its apparent height shrinks as it
    // folds toward the driver (t → 0) and it draws below the hinge when flat.
    final armMax = baseY - horizon - 8;
    final fold = math.cos((1 - t) * math.pi / 2 * 0.96); // 1 upright, ~0 flat
    final top = baseY - armMax * fold;
    final inset = baseW * 0.08;
    final frame = Path()
      ..moveTo(cx - baseW / 2 + inset, baseY)
      ..lineTo(cx - baseW / 2 + inset, top)
      ..lineTo(cx + baseW / 2 - inset, top)
      ..lineTo(cx + baseW / 2 - inset, baseY);
    if (moving) {
      canvas.drawPath(
          frame,
          Paint()
            ..color = hoop.withValues(alpha: 0.35)
            ..strokeWidth = 22
            ..style = PaintingStyle.stroke
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }
    canvas.drawPath(
        frame,
        Paint()
          ..color = hoop
          ..strokeWidth = 11
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    // Reflective strip on the crossbar, the same white as the bay paint.
    if (fold > 0.15) {
      canvas.drawLine(
        Offset(cx - baseW * 0.2, top),
        Offset(cx + baseW * 0.2, top),
        Paint()
          ..color = _paint
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final dx in [-1, 1]) {
      canvas.drawCircle(Offset(cx + dx * (baseW / 2 - inset), baseY), 6, Paint()..color = const Color(0xFF59626A));
    }
  }

  @override
  bool shouldRepaint(_BayPainter o) => o.t != t || o.hoop != hoop || o.slot != slot || o.moving != moving;
}

// ---------------------------------------------------------------------------
// Slide to lower

/// A track the driver drags across to lower the barrier: deliberate enough to
/// avoid pocket presses, fast enough for one thumb. Screen readers get a
/// plain button action.
class SlideToAct extends StatefulWidget {
  const SlideToAct({super.key, required this.label, required this.onSubmit, this.enabled = true, this.icon = Icons.south_rounded});
  final String label;
  final VoidCallback onSubmit;
  final bool enabled;
  final IconData icon;

  @override
  State<SlideToAct> createState() => _SlideToActState();
}

class _SlideToActState extends State<SlideToAct> {
  double _p = 0;

  static const double _h = 68;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = widget.enabled;
    final track = on ? scheme.primary : scheme.outlineVariant;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.label,
      onTap: on ? widget.onSubmit : null,
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, c) {
        final maxDx = c.maxWidth - _h;
        return GestureDetector(
          onHorizontalDragUpdate: on ? (d) => setState(() => _p = (_p + d.delta.dx / maxDx).clamp(0.0, 1.0)) : null,
          onHorizontalDragEnd: on
              ? (_) {
                  if (_p > 0.85) {
                    HapticFeedback.mediumImpact();
                    widget.onSubmit();
                  }
                  setState(() => _p = 0);
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: _h,
            decoration: BoxDecoration(
              color: track.withValues(alpha: on ? 0.14 : 0.5),
              borderRadius: BorderRadius.circular(_h / 2),
              border: Border.all(color: track, width: 2),
            ),
            child: Stack(alignment: Alignment.centerLeft, children: [
              // Painted dashes, like a lane marking, that fill as you slide.
              Positioned.fill(
                child: CustomPaint(painter: _DashPainter(progress: _p, color: track, start: _h)),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(left: _h * 0.6),
                  child: Text(widget.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800, color: on ? scheme.primary : scheme.outline)),
                ),
              ),
              Positioned(
                left: _p * maxDx,
                child: Container(
                  width: _h,
                  height: _h,
                  decoration: BoxDecoration(color: track, shape: BoxShape.circle),
                  child: Icon(widget.icon, color: on ? scheme.onPrimary : scheme.outline, size: 30),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter({required this.progress, required this.color, required this.start});
  final double progress;
  final Color color;
  final double start;

  @override
  void paint(Canvas canvas, Size s) {
    final y = s.height / 2;
    final end = start + (s.width - start * 1.2) * progress;
    final p = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var x = start * 0.6; x < end; x += 18) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 9, end), y), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter o) => o.progress != progress || o.color != color;
}

/// Octagon (stop-sign) shape used on the STOP control.
class OctagonIcon extends StatelessWidget {
  const OctagonIcon({super.key, this.size = 28, this.color = Colors.white});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _OctPainter(color));
}

class _OctPainter extends CustomPainter {
  _OctPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2;
    final c = Offset(r, r);
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = math.pi / 8 + i * math.pi / 4;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
    canvas.drawRect(Rect.fromCenter(center: c, width: r * 0.8, height: r * 0.8), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_OctPainter o) => o.color != color;
}

// ---------------------------------------------------------------------------
// Status helpers

Color statusColor(BarrierStatus s) {
  if (s.position == BarrierPosition.wiringFault || s.state.isFault) return BarrierColors.red;
  if (s.state == BarrierState.occBlock || s.state == BarrierState.stopped) return BarrierColors.amber;
  if (s.isMoving) return BarrierColors.amber;
  if (s.position == BarrierPosition.down) return BarrierColors.green;
  return BarrierColors.teal;
}

String statusLabel(BarrierStatus s) {
  if (s.position == BarrierPosition.wiringFault) return 'Fault: both switches';
  switch (s.state) {
    case BarrierState.lowering:
      return 'Moving: lowering';
    case BarrierState.raising:
      return 'Moving: raising';
    case BarrierState.timeout:
      return 'Fault: motor timeout';
    case BarrierState.faultStall:
      return 'Fault: stall';
    case BarrierState.tamper:
      return 'Fault: tamper';
    case BarrierState.fault:
      return 'Fault';
    case BarrierState.occBlock:
      return 'Car detected';
    case BarrierState.stopped:
      return 'Stopped';
    default:
      break;
  }
  switch (s.position) {
    case BarrierPosition.up:
      return 'Reserved';
    case BarrierPosition.down:
      return 'Open';
    default:
      return 'Unknown';
  }
}

IconData statusIcon(BarrierStatus s) {
  if (s.position == BarrierPosition.wiringFault || s.state.isFault) return Icons.error_rounded;
  if (s.isMoving) return Icons.sync_rounded;
  if (s.state == BarrierState.occBlock) return Icons.directions_car_filled_rounded;
  if (s.position == BarrierPosition.down) return Icons.lock_open_rounded;
  if (s.position == BarrierPosition.up) return Icons.lock_rounded;
  return Icons.help_outline_rounded;
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final BarrierStatus status;

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c, width: 1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(statusIcon(status), color: c, size: 18),
        const SizedBox(width: 8),
        Text(statusLabel(status),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Signal + battery

class SignalBars extends StatelessWidget {
  const SignalBars({super.key, required this.rssi, this.showValue = false});
  final int? rssi;
  final bool showValue;

  static int barsFor(int? rssi) {
    if (rssi == null) return 0;
    if (rssi >= -60) return 4;
    if (rssi >= -70) return 3;
    if (rssi >= -80) return 2;
    if (rssi >= -90) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final n = barsFor(rssi);
    final on = n <= 1 ? BarrierColors.amber : BarrierColors.teal;
    final off = Theme.of(context).colorScheme.outlineVariant;
    return Semantics(
      label: 'Signal ${rssi ?? 'unknown'} dBm',
      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 5,
            height: 6.0 + i * 4,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(color: i < n ? on : off, borderRadius: BorderRadius.circular(2)),
          ),
        if (showValue) ...[
          const SizedBox(width: 6),
          Text(rssi == null ? '--' : '$rssi', style: BarrierTheme.mono(size: 13)),
        ],
      ]),
    );
  }
}

class BatteryBadge extends StatelessWidget {
  const BatteryBadge({super.key, required this.mv});
  final int? mv;

  @override
  Widget build(BuildContext context) {
    final level = Battery.level(mv);
    final (label, color, icon) = switch (level) {
      BatteryLevel.good => ('Good', BarrierColors.green, Icons.battery_full_rounded),
      BatteryLevel.low => ('Low', BarrierColors.amber, Icons.battery_3_bar_rounded),
      BatteryLevel.replace => ('Replace', BarrierColors.red, Icons.battery_alert_rounded),
      BatteryLevel.unknown => ('--', BarrierColors.grey, Icons.battery_unknown_rounded),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w700)),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Charts / gauges

class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.color = BarrierColors.teal, this.height = 48});
  final List<int> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SparkPainter(values, color, Theme.of(context).colorScheme.outlineVariant)),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color, this.grid);
  final List<int> v;
  final Color color, grid;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawLine(Offset(0, s.height - 1), Offset(s.width, s.height - 1), Paint()..color = grid);
    if (v.length < 2) return;
    var lo = v.reduce(math.min).toDouble(), hi = v.reduce(math.max).toDouble();
    if (hi - lo < 20) {
      final mid = (hi + lo) / 2;
      lo = mid - 10;
      hi = mid + 10;
    }
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = i / (v.length - 1) * s.width;
      final y = s.height - 2 - (v[i] - lo) / (hi - lo) * (s.height - 4);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_SparkPainter o) => true;
}

/// Horizontal distance bar with the occupancy threshold marked.
class DistanceBar extends StatelessWidget {
  const DistanceBar({super.key, required this.label, required this.cm, required this.thresholdCm, this.maxCm = 300});
  final String label;
  final int cm;
  final int thresholdCm;
  final int maxCm;

  @override
  Widget build(BuildContext context) {
    final blocked = cm > 0 && cm < thresholdCm;
    final color = blocked ? BarrierColors.amber : BarrierColors.green;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: 28, child: Text(label, style: Theme.of(context).textTheme.labelLarge)),
        Expanded(
          child: LayoutBuilder(builder: (_, c) {
            final w = c.maxWidth;
            final thrX = (thresholdCm / maxCm).clamp(0.0, 1.0) * w;
            return SizedBox(
              height: 22,
              child: Stack(clipBehavior: Clip.none, children: [
                Container(decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(6))),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: (cm / maxCm).clamp(0.0, 1.0) * w,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                ),
                Positioned(left: thrX - 1, top: -4, bottom: -4, child: Container(width: 2, color: BarrierColors.red)),
              ]),
            );
          }),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 64,
          child: Text('$cm cm', textAlign: TextAlign.right, style: BarrierTheme.mono(size: 15, color: color)),
        ),
      ]),
    );
  }
}

/// Semicircle dial for MPU6050 tilt; red past 10 degrees.
class TiltDial extends StatelessWidget {
  const TiltDial({super.key, required this.degrees, this.size = 120});
  final double degrees;
  final double size;

  @override
  Widget build(BuildContext context) {
    final alert = degrees.abs() > 10;
    return SizedBox(
      width: size,
      height: size * 0.62,
      child: CustomPaint(
        painter: _TiltPainter(degrees, alert ? BarrierColors.red : BarrierColors.teal,
            Theme.of(context).colorScheme.outlineVariant),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Text('${degrees.toStringAsFixed(1)}°',
              style: BarrierTheme.mono(size: 16, color: alert ? BarrierColors.red : null)),
        ),
      ),
    );
  }
}

class _TiltPainter extends CustomPainter {
  _TiltPainter(this.deg, this.color, this.track);
  final double deg;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height - 20);
    final r = s.width / 2 - 8;
    final arc = Paint()
      ..color = track
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), math.pi, math.pi, false, arc);
    // ±10° alert band markers (dial shows ±45°)
    for (final m in [-10.0, 10.0]) {
      final a = -math.pi / 2 + m / 45 * (math.pi / 2);
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * (r - 8), c + Offset(math.cos(a), math.sin(a)) * (r + 6),
          Paint()
            ..color = BarrierColors.red
            ..strokeWidth = 2);
    }
    final a = -math.pi / 2 + (deg.clamp(-45, 45) / 45) * (math.pi / 2);
    canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * (r - 4),
        Paint()
          ..color = color
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TiltPainter o) => o.deg != deg || o.color != color;
}

class SwitchLight extends StatelessWidget {
  const SwitchLight({super.key, required this.label, required this.on, this.warn = false});
  final String label;
  final bool on;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final c = warn ? BarrierColors.red : (on ? BarrierColors.green : Theme.of(context).colorScheme.outlineVariant);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          boxShadow: on ? [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 8)] : null,
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ]);
  }
}

/// Titled card used across the admin dashboard.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.icon, required this.child, this.trailing, this.alert});
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;
  final Color? alert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The left rail encodes subsystem health: none when fine, amber/red otherwise.
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border(
          left: BorderSide(color: alert ?? scheme.outlineVariant, width: alert == null ? 2 : 6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(icon, size: 20, color: alert ?? scheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
            if (trailing != null) trailing!,
          ]),
          const SizedBox(height: 10),
          child,
        ]),
      ),
    );
  }
}

/// Label + big tabular value.
class Metric extends StatelessWidget {
  const Metric({super.key, required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(value, style: BarrierTheme.mono(size: 20, color: color)),
      ]);
}

// ---------------------------------------------------------------------------
// Mock debug panel

class MockDebugPanel extends StatelessWidget {
  const MockDebugPanel({super.key, required this.controller});
  final BarrierController controller;

  @override
  Widget build(BuildContext context) {
    final mock = controller.mock;
    final id = controller.deviceId;
    final bot = (mock != null && id != null) ? mock.bot(id) : null;
    if (bot == null) return const SizedBox.shrink();
    return Card(
      color: BarrierColors.amber.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: BarrierColors.amber),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.bug_report_rounded, color: BarrierColors.amber, size: 18),
            const SizedBox(width: 6),
            Text('Mock bot: inject faults', style: Theme.of(context).textTheme.labelLarge),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => bot.inject(MockFault.timeout), child: const Text('Next move: TIMEOUT')),
            OutlinedButton(onPressed: () => bot.inject(MockFault.tamper), child: const Text('TAMPER')),
            OutlinedButton(
              onPressed: () {
                bot.inject(MockFault.occBlock);
                controller.refreshTelemetry();
              },
              child: Text(bot.carPresent ? 'Remove car' : 'Park a car (OCC_BLOCK)'),
            ),
          ]),
        ]),
      ),
    );
  }
}
