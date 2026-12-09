import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'ble/barrier_auth.dart';
import 'controllers/barrier_controller.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/bot_scan_screen.dart';
import 'screens/diagnostics_wizard_screen.dart';
import 'screens/driver_screen.dart';
import 'theme/barrier_theme.dart';

/// Standalone launcher for the barrier screens, always in mock mode.
///
///   flutter run -t lib/barrier/barrier_demo_main.dart
///
/// On web, `?screen=driver|admin|fleet|wizard` opens a screen directly with a
/// mock bot already connected.
void main() {
  runApp(ChangeNotifierProvider(
    create: (_) => BarrierController(useMock: true, persist: false),
    child: const _DemoApp(),
  ));
}

class _DemoApp extends StatelessWidget {
  const _DemoApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: BarrierTheme.of(Brightness.light),
        darkTheme: BarrierTheme.of(Brightness.dark),
        home: const _Launcher(),
      );
}

class _Launcher extends StatefulWidget {
  const _Launcher();

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  Widget? _direct;

  @override
  void initState() {
    super.initState();
    final screen = Uri.base.queryParameters['screen'];
    if (screen != null) _openDirect(screen);
  }

  Future<void> _openDirect(String screen) async {
    final c = context.read<BarrierController>();
    switch (screen) {
      case 'driver':
        await c.connectAndAuth('MOCK-01', pin: '123456');
        setState(() => _direct = const DriverScreen());
      case 'admin':
        await c.connectAndAuth('MOCK-01', pin: '482916', role: BarrierRole.admin);
        setState(() => _direct = const AdminDashboardScreen());
      case 'fleet':
        setState(() => _direct = const BotScanScreen(admin: true));
      case 'wizard':
        setState(() => _direct = const DiagnosticsWizardScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_direct != null) return _direct!;
    return Scaffold(
      appBar: AppBar(title: const Text('Barrier demo (mock)')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        FilledButton(
          onPressed: () => Navigator.of(context).push(BotScanScreen.driverRoute(slotHint: 'A-12')),
          child: const Text('Driver: connect to my slot'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context).push(BotScanScreen.adminRoute()),
          child: const Text('Admin: barrier fleet'),
        ),
      ]),
    );
  }
}
