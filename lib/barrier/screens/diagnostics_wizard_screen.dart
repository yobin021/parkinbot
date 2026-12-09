import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/barrier_controller.dart';
import '../theme/barrier_theme.dart';

/// Six-step field troubleshooter for a barrier that won't move.
/// Each step is a yes/no check; "No" stops at a diagnosis with the fix.
class DiagnosticsWizardScreen extends StatefulWidget {
  const DiagnosticsWizardScreen({super.key});

  @override
  State<DiagnosticsWizardScreen> createState() => _DiagnosticsWizardScreenState();
}

class _Step {
  final String question;
  final String how;
  final String failTitle;
  final String failFix;

  /// Optional live reading shown beside the question when connected.
  final String? Function(BarrierController c)? live;
  final bool offerSelfTest;

  _Step({
    required this.question,
    required this.how,
    required this.failTitle,
    required this.failFix,
    this.live,
    this.offerSelfTest = false,
  });
}

final _steps = <_Step>[
  _Step(
    question: 'Does the app connect and accept the PIN?',
    how: 'Stand within 2 m of the barrier and connect from the fleet list.',
    failTitle: 'No Bluetooth link: power or controller',
    failFix: 'Check the 3S pack connector and main fuse. The ESP32 board LED should be lit. '
        'If it is dark, measure the 5 V buck output. If the LED is lit but the bot never advertises, reflash the firmware.',
    live: (c) => c.connected ? 'Connected now' : null,
  ),
  _Step(
    question: 'Is the pack voltage above 10.5 V?',
    how: 'Read it on the dashboard, or with a meter across the pack terminals.',
    failTitle: 'Battery too low to drive the motor',
    failFix: 'Charge or swap the pack. Below 9.9 V the ESP32 browns out under motor load, '
        'which shows as reset reason BROWNOUT on the dashboard.',
    live: (c) {
      final mv = c.telemetry?.batteryMv;
      return mv == null ? null : 'Live: ${(mv / 1000).toStringAsFixed(2)} V';
    },
  ),
  _Step(
    question: 'When you send Lower, do you hear the relay click?',
    how: 'The cut-off relay on GPIO 23 closes before the motor runs. Run a self-test and listen.',
    failTitle: 'Relay not switching',
    failFix: 'Check the relay coil supply and the GPIO 23 signal wire. Swap the relay module if the coil measures open.',
    offerSelfTest: true,
  ),
  _Step(
    question: 'Is there about 12 V across the L298N motor outputs while it should be moving?',
    how: 'Put a meter on OUT1 and OUT2 and run a self-test. Polarity flips between lower and raise.',
    failTitle: 'Motor driver fault',
    failFix: 'Check IN1 (GPIO 18) and IN2 (GPIO 19) wiring and the L298N 12 V input. '
        'A hot or discoloured L298N should be replaced.',
    offerSelfTest: true,
  ),
  _Step(
    question: 'Does the motor turn when wired straight to 12 V?',
    how: 'Disconnect the motor from the L298N and touch its leads to the pack for one second.',
    failTitle: 'Motor or gearbox seized',
    failFix: 'If the motor hums but the shaft does not turn, the worm gearbox is jammed; clear debris or replace the gearbox. '
        'If it is silent, the motor has failed.',
  ),
  _Step(
    question: 'Does the barrier reach the end and stop cleanly, without TIMEOUT?',
    how: 'Run a full cycle. The UP (GPIO 26) and DOWN (GPIO 27) switch lights should turn on at each end, never both at once.',
    failTitle: 'Limit switch problem',
    failFix: 'If it moves but times out after 6 s, the KW11 switch is misaligned or its wire is broken. '
        'If both switches show pressed, there is a short in the switch harness (FAULT_STALL).',
    live: (c) {
      final t = c.telemetry;
      if (t == null) return null;
      if (t.wiringShort) return 'Live: both switches pressed';
      return 'Live: up ${t.switchUp ? 'on' : 'off'}, down ${t.switchDown ? 'on' : 'off'}';
    },
    offerSelfTest: true,
  ),
];

class _DiagnosticsWizardScreenState extends State<DiagnosticsWizardScreen> {
  int _i = 0;
  int? _failedAt;
  bool _allPassed = false;

  void _answer(bool yes) {
    setState(() {
      if (!yes) {
        _failedAt = _i;
      } else if (_i == _steps.length - 1) {
        _allPassed = true;
      } else {
        _i++;
      }
    });
  }

  void _restart() => setState(() {
        _i = 0;
        _failedAt = null;
        _allPassed = false;
      });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BarrierController>();
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    Widget body;
    if (_failedAt != null) {
      final s = _steps[_failedAt!];
      body = _Result(
        color: BarrierColors.red,
        icon: Icons.build_circle_rounded,
        title: s.failTitle,
        text: s.failFix,
        onRestart: _restart,
        onBack: () => setState(() => _failedAt = null),
      );
    } else if (_allPassed) {
      body = _Result(
        color: BarrierColors.green,
        icon: Icons.check_circle_rounded,
        title: 'Hardware checks passed',
        text: 'Power, relay, driver, motor and switches all respond. If the barrier still misbehaves, '
            'export the event log and look for AUTHFAIL, OCC_BLOCK or TIMEOUT patterns.',
        onRestart: _restart,
      );
    } else {
      final s = _steps[_i];
      final live = s.live?.call(c);
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Step ${_i + 1} of ${_steps.length}', style: t.labelLarge?.copyWith(color: scheme.primary)),
        const SizedBox(height: 8),
        Text(s.question, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.25)),
        const SizedBox(height: 12),
        Text(s.how, style: t.bodyLarge?.copyWith(color: scheme.onSurfaceVariant, height: 1.45)),
        if (live != null) ...[
          const SizedBox(height: 16),
          Text(live, style: BarrierTheme.mono(size: 16, color: scheme.primary)),
        ],
        if (s.offerSelfTest && c.isAdmin) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: c.status.isMoving ? null : c.selfTest,
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: Text(c.status.isMoving ? 'Running…' : 'Run self-test'),
            ),
          ),
        ],
        const Spacer(),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _answer(false),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                side: const BorderSide(color: BarrierColors.red, width: 1.5),
                foregroundColor: BarrierColors.red,
              ),
              child: const Text('No'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => _answer(true),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
              child: const Text('Yes'),
            ),
          ),
        ]),
        if (_i > 0)
          TextButton(onPressed: () => setState(() => _i--), child: const Text('Previous step')),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Barrier won\'t move')),
      body: SafeArea(
        child: Column(children: [
          // Progress: one segment per check, red where it stopped.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(children: [
              for (var k = 0; k < _steps.length; k++)
                Expanded(
                  child: Container(
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: _failedAt == k
                          ? BarrierColors.red
                          : (k < _i || _allPassed)
                              ? BarrierColors.green
                              : k == _i
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                    ),
                  ),
                ),
            ]),
          ),
          Expanded(child: Padding(padding: const EdgeInsets.all(20), child: body)),
        ]),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.color, required this.icon, required this.title, required this.text, required this.onRestart, this.onBack});
  final Color color;
  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onRestart;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Icon(icon, size: 56, color: color),
      const SizedBox(height: 12),
      Text(title, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: color)),
      const SizedBox(height: 12),
      Text(text, style: t.bodyLarge?.copyWith(height: 1.5)),
      const Spacer(),
      if (onBack != null)
        OutlinedButton(onPressed: onBack, child: const Text('Back to this check')),
      const SizedBox(height: 8),
      FilledButton(onPressed: onRestart, child: const Text('Start over')),
    ]);
  }
}
