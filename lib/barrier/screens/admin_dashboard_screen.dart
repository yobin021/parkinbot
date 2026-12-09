import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/barrier_controller.dart';
import '../models/barrier_models.dart';
import '../theme/barrier_theme.dart';
import '../widgets/barrier_widgets.dart';
import 'config_editor_screen.dart';
import 'diagnostics_wizard_screen.dart';
import 'event_log_screen.dart';

/// Live 1 Hz diagnostics for one bot, plus maintenance actions.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  BarrierController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = context.read<BarrierController>();
    if (!identical(c, _c)) {
      _c?.removeListener(_onChange);
      _c = c..addListener(_onChange);
    }
  }

  @override
  void dispose() {
    _c?.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    final c = _c!;
    final n = c.takeNotice();
    if (n != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(n)));
    }
    if (c.phase == LinkPhase.idle && mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _confirm(String title, String body, Future<bool> Function() action, {bool danger = false}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: BarrierColors.red) : null,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final sent = await action();
      if (sent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title sent.')));
      }
    }
  }

  void _push(Widget w) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => BarrierThemed(child: w)));

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BarrierController>();
    final tm = c.telemetry;
    final v2 = c.protocolVersion >= 2;
    final s = c.status;

    return Scaffold(
      appBar: AppBar(
        title: Text(c.slotName.isEmpty ? 'Diagnostics' : 'Slot ${c.slotName}'),
        actions: [
          Padding(padding: const EdgeInsets.only(right: 12), child: SignalBars(rssi: c.rssi, showValue: true)),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'log':
                  _push(const EventLogScreen());
                case 'config':
                  _push(const ConfigEditorScreen());
                case 'wizard':
                  _push(const DiagnosticsWizardScreen());
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'log', enabled: v2, child: const ListTile(leading: Icon(Icons.receipt_long_rounded), title: Text('Event log'))),
              PopupMenuItem(value: 'config', enabled: v2, child: const ListTile(leading: Icon(Icons.tune_rounded), title: Text('Configuration'))),
              const PopupMenuItem(value: 'wizard', child: ListTile(leading: Icon(Icons.medical_services_outlined), title: Text('Diagnostics wizard'))),
            ],
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        // Live state header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              SizedBox(width: 120, child: BarrierIllustration(status: s, height: 100, compact: true)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  StatusChip(status: s),
                  const SizedBox(height: 8),
                  Text('Raw: ${s.raw.isEmpty ? '--' : s.raw}', style: BarrierTheme.mono(size: 13)),
                  Text('Firmware ${c.info?.fw ?? tm?.fw ?? '?'}, protocol v${c.protocolVersion}',
                      style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        if (!v2)
          const SectionCard(
            title: 'Legacy firmware (v1)',
            icon: Icons.info_outline_rounded,
            alert: BarrierColors.amber,
            child: Text('This bot runs v1 firmware. Telemetry, event logs and configuration need v2. '
                'Motor commands and status still work.'),
          ),
        if (v2 && tm == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (tm != null) ...[
          _batteryCard(c, tm),
          const SizedBox(height: 12),
          _motorCard(tm),
          const SizedBox(height: 12),
          _ultrasonicCard(c, tm),
          const SizedBox(height: 12),
          _radarCard(tm),
          const SizedBox(height: 12),
          _systemCard(c, tm),
        ],
        const SizedBox(height: 12),
        _actionsCard(c),
        if (c.useMock) ...[
          const SizedBox(height: 12),
          MockDebugPanel(controller: c),
        ],
        const SizedBox(height: 80),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BarrierColors.red,
        foregroundColor: Colors.white,
        onPressed: c.stop,
        icon: const OctagonIcon(size: 22),
        label: Text('STOP', style: BarrierTheme.mono(size: 18, weight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }

  Widget _batteryCard(BarrierController c, Telemetry tm) {
    final mv = tm.batteryMv ?? 0;
    final level = tm.batteryLevel;
    final color = switch (level) {
      BatteryLevel.replace => BarrierColors.red,
      BatteryLevel.low => BarrierColors.amber,
      _ => BarrierColors.green,
    };
    return SectionCard(
      title: 'Battery (3S Li-ion)',
      icon: Icons.battery_charging_full_rounded,
      alert: level == BatteryLevel.replace ? BarrierColors.red : (level == BatteryLevel.low ? BarrierColors.amber : null),
      trailing: BatteryBadge(mv: mv),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Metric(label: 'Pack voltage', value: '${(mv / 1000).toStringAsFixed(2)} V', color: color)),
          Expanded(child: Metric(label: 'Estimate', value: '${Battery.percent(mv).round()} %')),
          Expanded(child: Metric(label: 'Raw', value: '$mv mV')),
        ]),
        const SizedBox(height: 12),
        Sparkline(values: c.batteryHistory, color: color),
        const SizedBox(height: 4),
        Text(
          level == BatteryLevel.replace
              ? 'Below 9.9 V: replace or charge now, brownouts likely.'
              : level == BatteryLevel.low
                  ? 'Below 10.5 V: schedule a battery swap.'
                  : 'This session, ${c.batteryHistory.length} samples.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ]),
    );
  }

  Widget _motorCard(Telemetry tm) {
    final dir = tm.direction < 0 ? 'Lowering' : (tm.direction > 0 ? 'Raising' : 'Idle');
    final slow = tm.lastMoveMs > 4000;
    return SectionCard(
      title: 'Motor & limit switches',
      icon: Icons.settings_rounded,
      alert: tm.wiringShort ? BarrierColors.red : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 24, runSpacing: 12, children: [
          Metric(label: 'State', value: tm.state.isEmpty ? '--' : tm.state),
          Metric(label: 'Direction', value: dir, color: tm.direction != 0 ? BarrierColors.amber : null),
          Metric(label: 'Cycles', value: '${tm.cycles}'),
          Metric(label: 'Timeouts', value: '${tm.timeouts}', color: tm.timeouts > 0 ? BarrierColors.amber : null),
          Metric(label: 'Last move', value: '${tm.lastMoveMs} ms', color: slow ? BarrierColors.amber : null),
        ]),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          SwitchLight(label: 'Up switch', on: tm.switchUp, warn: tm.wiringShort),
          SwitchLight(label: 'Down switch', on: tm.switchDown, warn: tm.wiringShort),
        ]),
        if (tm.wiringShort)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Both limit switches are pressed at once. Check switch wiring for a short (FAULT_STALL).',
                style: TextStyle(color: BarrierColors.red, fontWeight: FontWeight.w700)),
          ),
        if (slow && !tm.wiringShort)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Moves are taking over 4 s. The gearbox may be wearing or the battery sagging.',
                style: TextStyle(color: BarrierColors.amber)),
          ),
      ]),
    );
  }

  Widget _ultrasonicCard(BarrierController c, Telemetry tm) => SectionCard(
        title: 'Ultrasonic occupancy',
        icon: Icons.sensors_rounded,
        trailing: TextButton.icon(
          onPressed: c.pingUltrasonic,
          icon: const Icon(Icons.radar_rounded),
          label: const Text('Ping now'),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DistanceBar(label: 'd1', cm: tm.d1, thresholdCm: tm.thresholdCm),
          DistanceBar(label: 'd2', cm: tm.d2, thresholdCm: tm.thresholdCm),
          const SizedBox(height: 6),
          Row(children: [
            Icon(tm.occupied ? Icons.directions_car_filled_rounded : Icons.check_circle_rounded,
                color: tm.occupied ? BarrierColors.amber : BarrierColors.green, size: 18),
            const SizedBox(width: 6),
            Text(tm.occupied ? 'Occupied: raise is blocked' : 'Clear', style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('threshold ${tm.thresholdCm} cm', style: BarrierTheme.mono(size: 12, color: BarrierColors.red)),
          ]),
        ]),
      );

  Widget _radarCard(Telemetry tm) => SectionCard(
        title: 'Radar & tamper',
        icon: Icons.shield_outlined,
        alert: tm.tiltAlert ? BarrierColors.red : null,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          TiltDial(degrees: tm.tiltDeg),
          const SizedBox(width: 16),
          Expanded(
            child: Wrap(spacing: 20, runSpacing: 12, children: [
              Metric(label: 'RCWL motion', value: tm.radar ? 'Motion' : 'Still', color: tm.radar ? BarrierColors.amber : null),
              Metric(label: 'Temperature', value: '${tm.tempC.toStringAsFixed(1)} °C'),
              Metric(label: 'Tamper count', value: '${tm.tamperCount}', color: tm.tamperCount > 0 ? BarrierColors.red : null),
            ]),
          ),
        ]),
      );

  Widget _systemCard(BarrierController c, Telemetry tm) {
    final up = Duration(seconds: tm.uptimeS);
    final upStr = '${up.inHours}h ${up.inMinutes.remainder(60)}m ${up.inSeconds.remainder(60)}s';
    return SectionCard(
      title: 'System',
      icon: Icons.memory_rounded,
      alert: tm.brownout ? BarrierColors.red : null,
      child: Wrap(spacing: 24, runSpacing: 12, children: [
        Metric(label: 'Firmware', value: c.info?.fw ?? (tm.fw.isEmpty ? '?' : tm.fw)),
        Metric(label: 'Uptime', value: upStr),
        Metric(label: 'Reset reason', value: tm.resetReason.isEmpty ? '--' : tm.resetReason,
            color: tm.brownout ? BarrierColors.red : null),
        if (c.info != null) Metric(label: 'Bot ID', value: c.info!.id),
      ]),
    );
  }

  Widget _actionsCard(BarrierController c) {
    Widget btn(String label, IconData icon, VoidCallback onTap, {Color? color}) => OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, color: color),
          label: Text(label, style: TextStyle(color: color)),
          style: color == null ? null : OutlinedButton.styleFrom(side: BorderSide(color: color, width: 1.5)),
        );
    return SectionCard(
      title: 'Maintenance actions',
      icon: Icons.build_rounded,
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        btn('Lower', Icons.south_rounded, c.lower),
        btn('Raise', Icons.north_rounded, c.raise),
        btn('Self-test motor', Icons.play_circle_outline_rounded,
            () => _confirm('Self-test', 'The barrier will run a full cycle. Make sure the slot is clear.', c.selfTest)),
        btn('Clear faults', Icons.cleaning_services_rounded, () => c.clearFault()),
        btn('Reset counters', Icons.restart_alt_rounded,
            () => _confirm('Reset counters', 'Cycle, timeout and tamper counters go back to zero.', c.zeroCounters)),
        btn('Reboot', Icons.power_settings_new_rounded,
            () => _confirm('Reboot', 'The bot will restart and this connection will drop.', c.reboot)),
        btn('Emergency raise override', Icons.warning_amber_rounded, color: BarrierColors.red, () => _confirm(
              'Emergency raise',
              'Sends Raise even if the app sees a car. The firmware may still refuse with OCC_BLOCK. '
                  'Only do this when you can see the slot is empty.',
              c.emergencyRaiseOverride,
              danger: true,
            )),
      ]),
    );
  }
}
