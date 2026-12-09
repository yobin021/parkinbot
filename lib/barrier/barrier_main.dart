import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/barrier_controller.dart';
import 'screens/bot_scan_screen.dart';
import 'screens/diagnostics_wizard_screen.dart';
import 'theme/barrier_theme.dart';

/// Standalone "ParkinToday Barrier" app for testing against real ESP32 bots.
///
/// Uses real Bluetooth by default. The scan screen's mock switch still works
/// and is remembered between launches.
///
///   flutter build apk --release -t lib/barrier/barrier_main.dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(
    create: (_) => BarrierController(useMock: false),
    child: const _BarrierApp(),
  ));
}

class _BarrierApp extends StatelessWidget {
  const _BarrierApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ParkinToday Barrier',
        debugShowCheckedModeBanner: false,
        theme: BarrierTheme.of(Brightness.light),
        darkTheme: BarrierTheme.of(Brightness.dark),
        home: const _Home(),
      );
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BarrierController>();
    return Scaffold(
      appBar: AppBar(title: const Text('ParkinToday Barrier')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(c.useMock ? 'Mode: mock (simulated bots)' : 'Mode: real Bluetooth',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.directions_car_rounded),
          onPressed: () => Navigator.of(context).push(BotScanScreen.driverRoute()),
          label: const Text('Driver: connect to my slot'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.admin_panel_settings_rounded),
          onPressed: () => Navigator.of(context).push(BotScanScreen.adminRoute()),
          label: const Text('Admin: barrier fleet'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.build_rounded),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const DiagnosticsWizardScreen())),
          label: const Text('Diagnostics wizard'),
        ),
      ]),
    );
  }
}
