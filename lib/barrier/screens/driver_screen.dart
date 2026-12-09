import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../controllers/barrier_controller.dart';
import '../models/barrier_models.dart';
import '../theme/barrier_theme.dart';
import '../widgets/barrier_widgets.dart';

/// Driver view: one screen, big controls, STOP always reachable.
class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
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

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BarrierController>();
    final s = c.status;
    final moving = s.isMoving;
    final t = Theme.of(context).textTheme;
    final slot = c.slotName;
    final atDown = s.position == BarrierPosition.down;
    final atUp = s.position == BarrierPosition.up;
    final carBlocks = c.occupied;

    return Scaffold(
      appBar: AppBar(
        title: Text(slot.isEmpty ? 'Your slot' : 'Slot $slot'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SignalBars(rssi: c.rssi),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: BatteryBadge(mv: c.telemetry?.batteryMv),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), children: [
              BarrierIllustration(status: s, slot: slot, height: 260),
              const SizedBox(height: 16),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                StatusChip(status: s),
                const SizedBox(width: 12),
                Expanded(child: Text(_hint(s, carBlocks), style: t.bodyMedium)),
              ]),
              const SizedBox(height: 24),
              SlideToAct(
                label: atDown ? 'Barrier is down' : 'Slide to lower barrier',
                enabled: !moving && !atDown,
                onSubmit: c.lower,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: moving || atUp || carBlocks
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        c.raise();
                      },
                icon: Icon(carBlocks ? Icons.directions_car_filled_rounded : Icons.north_rounded),
                label: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Raise Barrier'),
                  Text(carBlocks ? 'car detected, drive out first' : 'reserve my slot',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                ]),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
              ),
              if (c.useMock) ...[
                const SizedBox(height: 20),
                MockDebugPanel(controller: c),
              ],
            ]),
          ),
          // STOP is pinned outside the scroll view so it can never be scrolled away.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: _StopButton(active: moving, onPressed: c.stop),
          ),
        ]),
      ),
    );
  }

  String _hint(BarrierStatus s, bool car) {
    if (s.state == BarrierState.timeout) return 'The motor stopped before reaching its end position. Contact support if this repeats.';
    if (s.state == BarrierState.tamper) return 'Tamper alert. The property team has been notified.';
    if (s.position == BarrierPosition.wiringFault) return 'Both limit switches are pressed. This barrier needs service.';
    if (s.isMoving) return 'Keep clear of the barrier.';
    if (car) return 'A car is detected in the slot. Raising is disabled.';
    if (s.position == BarrierPosition.down) return 'Slot is open. Drive in or out.';
    if (s.position == BarrierPosition.up) return 'Slot is reserved and locked.';
    return 'Waiting for barrier position…';
  }
}

class _StopButton extends StatelessWidget {
  const _StopButton({required this.active, required this.onPressed});
  final bool active;
  final Future<bool> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    // Always enabled: STOP must never be blocked. It is visually loud while moving.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: active ? [BoxShadow(color: BarrierColors.red.withValues(alpha: 0.45), blurRadius: 18, spreadRadius: 1)] : null,
      ),
      child: FilledButton.icon(
        onPressed: () {
          HapticFeedback.heavyImpact();
          onPressed();
        },
        icon: const OctagonIcon(size: 28),
        label: Text('STOP', style: BarrierTheme.mono(size: 22, weight: FontWeight.w800, color: Colors.white)),
        style: FilledButton.styleFrom(
          backgroundColor: BarrierColors.red,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(64),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
