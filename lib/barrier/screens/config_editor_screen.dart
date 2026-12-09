import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../controllers/barrier_controller.dart';
import '../theme/barrier_theme.dart';

/// Edits the CONFIG characteristic JSON. Known keys get proper fields; any
/// other keys the firmware returns are shown as plain text fields and written
/// back unchanged unless edited.
///
/// Known keys: `slot`, `name`, `occ_cm`, `motor_timeout_ms`, `auto_raise_s`,
/// and write-only `user_pin` / `admin_pin`.
class ConfigEditorScreen extends StatefulWidget {
  const ConfigEditorScreen({super.key});

  @override
  State<ConfigEditorScreen> createState() => _ConfigEditorScreenState();
}

class _Field {
  final String key;
  final String label;
  final String? help;
  final bool numeric;
  final int? min, max;
  const _Field(this.key, this.label, {this.help, this.numeric = false, this.min, this.max});
}

class _ConfigEditorScreenState extends State<ConfigEditorScreen> {
  static const _fields = [
    _Field('slot', 'Slot name', help: 'Shown to drivers, e.g. A-12'),
    _Field('name', 'Advertised name'),
    _Field('occ_cm', 'Occupancy threshold (cm)', numeric: true, min: 30, max: 300,
        help: 'Below this distance the slot counts as occupied and raise is blocked. Default 120.'),
    _Field('motor_timeout_ms', 'Motor timeout (ms)', numeric: true, min: 1000, max: 15000,
        help: 'Hard cut-off if no limit switch is reached. Default 6000.'),
    _Field('auto_raise_s', 'Auto-raise after leave (s)', numeric: true, min: 0, max: 3600, help: '0 disables.'),
  ];

  final _form = GlobalKey<FormState>();
  Map<String, dynamic>? _cfg;
  final _ctl = <String, TextEditingController>{};
  final _userPin = TextEditingController();
  final _adminPin = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _ctl.values) {
      c.dispose();
    }
    _userPin.dispose();
    _adminPin.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final cfg = await context.read<BarrierController>().readConfig();
      for (final e in cfg.entries) {
        _ctl[e.key] = TextEditingController(text: '${e.value ?? ''}');
      }
      for (final f in _fields) {
        _ctl.putIfAbsent(f.key, () => TextEditingController());
      }
      setState(() => _cfg = cfg);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final out = <String, dynamic>{..._cfg!};
    for (final e in _ctl.entries) {
      final f = _fields.where((f) => f.key == e.key).firstOrNull;
      final orig = _cfg![e.key];
      final text = e.value.text.trim();
      if (f?.numeric == true || orig is num) {
        out[e.key] = num.tryParse(text) ?? orig;
      } else if (orig is bool) {
        out[e.key] = text == 'true' || text == '1';
      } else {
        out[e.key] = text;
      }
    }
    if (_userPin.text.isNotEmpty) out['user_pin'] = _userPin.text;
    if (_adminPin.text.isNotEmpty) out['admin_pin'] = _adminPin.text;

    final ctrl = context.read<BarrierController>();
    final changingPins = _userPin.text.isNotEmpty || _adminPin.text.isNotEmpty;
    if (changingPins) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Change PINs?'),
          content: const Text('Drivers and admins will need the new PIN on their next connection. '
              'Make sure you have recorded it.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Change')),
          ],
        ),
      );
      if (ok != true) return;
    }

    if (!mounted) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ctrl.writeConfig(out);
      _userPin.clear();
      _adminPin.clear();
      messenger.showSnackBar(const SnackBar(content: Text('Configuration saved to the barrier.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Save failed: $e'), backgroundColor: BarrierColors.red));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _pinValidator(String? v) {
    if (v == null || v.isEmpty) return null;
    if (v.length < 4 || v.length > 8) return 'Use 4 to 8 digits';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final extraKeys = _cfg?.keys.where((k) => !_fields.any((f) => f.key == k)).toList() ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Configuration')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
              : Form(
                  key: _form,
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    for (final f in _fields) ...[
                      TextFormField(
                        controller: _ctl[f.key],
                        keyboardType: f.numeric ? TextInputType.number : TextInputType.text,
                        inputFormatters: f.numeric ? [FilteringTextInputFormatter.digitsOnly] : null,
                        style: f.numeric ? BarrierTheme.mono(size: 16) : null,
                        decoration: InputDecoration(labelText: f.label, helperText: f.help, helperMaxLines: 2),
                        validator: (v) {
                          if (!f.numeric || v == null || v.isEmpty) return null;
                          final n = int.tryParse(v);
                          if (n == null) return 'Enter a number';
                          if (f.min != null && n < f.min!) return 'Minimum ${f.min}';
                          if (f.max != null && n > f.max!) return 'Maximum ${f.max}';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                    for (final k in extraKeys) ...[
                      TextFormField(controller: _ctl[k], decoration: InputDecoration(labelText: k)),
                      const SizedBox(height: 14),
                    ],
                    const Divider(height: 32),
                    Text('Change PINs', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Leave blank to keep the current PIN.'),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _userPin,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
                      decoration: const InputDecoration(labelText: 'New driver PIN'),
                      validator: _pinValidator,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _adminPin,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
                      decoration: const InputDecoration(labelText: 'New admin PIN'),
                      validator: _pinValidator,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save_rounded),
                      label: const Text('Write to barrier'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                    ),
                  ]),
                ),
    );
  }
}
