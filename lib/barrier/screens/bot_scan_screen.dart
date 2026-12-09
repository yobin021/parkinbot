import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../ble/barrier_auth.dart';
import '../controllers/barrier_controller.dart';
import '../theme/barrier_theme.dart';
import '../widgets/barrier_widgets.dart';
import 'admin_dashboard_screen.dart';
import 'diagnostics_wizard_screen.dart';
import 'driver_screen.dart';

enum FleetSort { rssi, battery, fault }

/// Finds nearby bots. Driver mode picks a bot and asks for the slot PIN.
/// Admin mode is the fleet scanner: discovered + saved bots, sortable.
class BotScanScreen extends StatefulWidget {
  const BotScanScreen({super.key, this.admin = false, this.slotHint});

  /// Opens the driver flow, optionally pre-selecting the bot for a slot.
  static Route<void> driverRoute({String? slotHint}) => MaterialPageRoute(
      builder: (_) => BarrierThemed(child: BotScanScreen(slotHint: slotHint)));

  static Route<void> adminRoute() =>
      MaterialPageRoute(builder: (_) => const BarrierThemed(child: BotScanScreen(admin: true)));

  final bool admin;
  final String? slotHint;

  @override
  State<BotScanScreen> createState() => _BotScanScreenState();
}

class _FleetRow {
  final String id;
  final String name;
  final String slot;
  final int? rssi;
  final int? mv;
  final bool fault;
  final bool inRange;
  final bool isMock;
  _FleetRow(this.id, this.name, this.slot, this.rssi, this.mv, this.fault, this.inRange, this.isMock);
}

class _BotScanScreenState extends State<BotScanScreen> {
  FleetSort _sort = FleetSort.rssi;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<BarrierController>().startScan());
  }

  @override
  void dispose() {
    // Fire and forget; the controller outlives this screen.
    _ctrl?.stopScan();
    super.dispose();
  }

  BarrierController? _ctrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ctrl = context.read<BarrierController>();
  }

  List<_FleetRow> _rows(BarrierController c) {
    final rows = <String, _FleetRow>{};
    for (final s in c.savedBots) {
      if (s.id.startsWith('MOCK-') != c.useMock) continue;
      rows[s.id] = _FleetRow(s.id, s.name, s.slot, null, s.lastBatteryMv, s.lastFault, false, c.useMock);
    }
    for (final d in c.scanResults) {
      final saved = rows[d.id];
      rows[d.id] = _FleetRow(d.id, d.name, saved?.slot ?? '', d.rssi, saved?.mv, saved?.fault ?? false, true, d.isMock);
    }
    final list = rows.values.toList();
    int rssiOf(_FleetRow r) => r.rssi ?? -999;
    switch (_sort) {
      case FleetSort.rssi:
        list.sort((a, b) => rssiOf(b).compareTo(rssiOf(a)));
      case FleetSort.battery:
        list.sort((a, b) => (a.mv ?? 1 << 30).compareTo(b.mv ?? 1 << 30));
      case FleetSort.fault:
        list.sort((a, b) {
          final f = (b.fault ? 1 : 0).compareTo(a.fault ? 1 : 0);
          return f != 0 ? f : rssiOf(b).compareTo(rssiOf(a));
        });
    }
    if (!widget.admin && widget.slotHint != null) {
      // Put the booked slot's bot first for drivers.
      final hint = widget.slotHint!.toUpperCase();
      list.sort((a, b) {
        bool m(_FleetRow r) => r.slot.toUpperCase() == hint || r.name.toUpperCase().contains(hint);
        return (m(b) ? 1 : 0).compareTo(m(a) ? 1 : 0);
      });
    }
    if (!widget.admin) list.removeWhere((r) => !r.inRange);
    return list;
  }

  Future<void> _open(_FleetRow row) async {
    final c = context.read<BarrierController>();
    final role = widget.admin ? BarrierRole.admin : BarrierRole.user;
    final result = await showModalBottomSheet<_PinResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BarrierThemed(
        child: _PinSheet(
          title: row.slot.isNotEmpty ? 'Slot ${row.slot}' : row.name,
          admin: widget.admin,
          isMock: c.useMock,
          initialPin: c.cachedPin(row.id, role),
        ),
      ),
    );
    if (result == null || !mounted) return;
    final granted = await c.connectAndAuth(row.id, pin: result.pin, role: role, rememberPin: result.remember);
    if (!mounted) return;
    final notice = c.takeNotice();
    if (granted == null) {
      _snack(c.error ?? 'Could not connect.', error: true);
      return;
    }
    if (notice != null) _snack(notice);
    final screen = granted == BarrierRole.admin ? const AdminDashboardScreen() : const DriverScreen();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => BarrierThemed(child: screen)));
    await c.disconnect();
    if (mounted) c.startScan();
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? BarrierColors.red : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BarrierController>();
    final rows = _rows(c);
    final busy = c.phase == LinkPhase.connecting || c.phase == LinkPhase.authenticating;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.admin ? 'Barrier fleet' : 'Connect to your slot'),
        actions: [
          if (widget.admin)
            IconButton(
              tooltip: 'Diagnostics wizard',
              icon: const Icon(Icons.medical_services_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const BarrierThemed(child: DiagnosticsWizardScreen()))),
            ),
          IconButton(
            tooltip: 'Scan again',
            icon: c.scanning
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
            onPressed: c.scanning ? null : c.startScan,
          ),
        ],
      ),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Card(
            child: SwitchListTile(
              value: c.useMock,
              onChanged: (v) async {
                await c.setUseMock(v);
                c.startScan();
              },
              title: const Text('Mock mode'),
              subtitle: Text(c.useMock
                  ? 'Simulated bots. User PIN 123456, admin PIN 482916.'
                  : 'Using real Bluetooth.'),
              secondary: Icon(c.useMock ? Icons.science_rounded : Icons.bluetooth_rounded, color: scheme.primary),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.admin)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<FleetSort>(
                segments: const [
                  ButtonSegment(value: FleetSort.rssi, label: Text('Signal'), icon: Icon(Icons.network_cell_rounded)),
                  ButtonSegment(value: FleetSort.battery, label: Text('Battery'), icon: Icon(Icons.battery_std_rounded)),
                  ButtonSegment(value: FleetSort.fault, label: Text('Faults'), icon: Icon(Icons.error_outline_rounded)),
                ],
                selected: {_sort},
                onSelectionChanged: (s) => setState(() => _sort = s.first),
              ),
            ),
          if (c.error != null && c.phase != LinkPhase.failed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _Banner(text: c.error!, color: BarrierColors.red, icon: Icons.bluetooth_disabled_rounded),
            ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(children: [
                Icon(Icons.bluetooth_searching_rounded, size: 56, color: scheme.outline),
                const SizedBox(height: 12),
                Text(c.scanning ? 'Looking for barriers nearby…' : 'No barriers found. Stand next to the slot and scan again.',
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
              ]),
            ),
          for (final r in rows) ...[
            _BotTile(row: r, admin: widget.admin, onTap: busy || !r.inRange ? null : () => _open(r)),
            const SizedBox(height: 8),
          ],
        ]),
        if (busy)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.35),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(c.phase == LinkPhase.connecting ? 'Connecting…' : 'Checking PIN…'),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _BotTile extends StatelessWidget {
  const _BotTile({required this.row, required this.admin, this.onTap});
  final _FleetRow row;
  final bool admin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: row.fault ? BarrierColors.red : Theme.of(context).colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: BarrierColors.teal.withValues(alpha: 0.12),
                child: row.slot.isEmpty
                    ? const Icon(Icons.local_parking_rounded, color: BarrierColors.tealDark)
                    : Text(row.slot, style: BarrierTheme.mono(size: 12, color: BarrierColors.tealDark)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(row.slot.isNotEmpty ? 'Slot ${row.slot}' : row.name,
                      style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                      row.slot.isEmpty
                          ? (row.inRange ? 'Not connected before' : 'Out of range')
                          : (row.inRange ? row.name : '${row.name}, out of range'),
                      style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  if (admin && (row.mv != null || row.fault))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(children: [
                        if (row.mv != null) ...[
                          BatteryBadge(mv: row.mv),
                          const SizedBox(width: 6),
                          Text('${(row.mv! / 1000).toStringAsFixed(2)} V', style: BarrierTheme.mono(size: 12)),
                          const SizedBox(width: 12),
                        ],
                        if (row.fault)
                          const Row(children: [
                            Icon(Icons.error_rounded, color: BarrierColors.red, size: 16),
                            SizedBox(width: 4),
                            Text('Fault', style: TextStyle(color: BarrierColors.red, fontWeight: FontWeight.w700)),
                          ]),
                      ]),
                    ),
                ]),
              ),
              SignalBars(rssi: row.rssi, showValue: admin),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.outline),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color, required this.icon});
  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Row(children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );
}

class _PinResult {
  final String pin;
  final bool remember;
  _PinResult(this.pin, this.remember);
}

class _PinSheet extends StatefulWidget {
  const _PinSheet({required this.title, required this.admin, required this.isMock, required this.initialPin});
  final String title;
  final bool admin;
  final bool isMock;
  final Future<String?> initialPin;

  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> {
  final _pin = TextEditingController();
  bool _remember = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    widget.initialPin.then((p) {
      if (p != null && mounted) {
        setState(() {
          _pin.text = p;
          _remember = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _submit() {
    if (_pin.text.length < 4) return;
    Navigator.of(context).pop(_PinResult(_pin.text, _remember));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(widget.admin ? 'Enter the admin PIN for this barrier.' : 'Enter the slot PIN from your booking.'),
        const SizedBox(height: 16),
        TextField(
          controller: _pin,
          autofocus: true,
          obscureText: _obscure,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
          style: BarrierTheme.mono(size: 24),
          decoration: InputDecoration(
            labelText: widget.admin ? 'Admin PIN' : 'Slot PIN',
            helperText: widget.isMock ? (widget.admin ? 'Mock admin PIN: 482916' : 'Mock user PIN: 123456') : null,
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          onSubmitted: (_) => _submit(),
          onChanged: (_) => setState(() {}),
        ),
        CheckboxListTile(
          value: _remember,
          onChanged: (v) => setState(() => _remember = v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Remember PIN on this phone'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _pin.text.length >= 4 ? _submit : null,
          icon: const Icon(Icons.bluetooth_connected_rounded),
          label: const Text('Connect'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        ),
      ]),
    );
  }
}

