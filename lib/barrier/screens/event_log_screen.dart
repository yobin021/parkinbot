import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../controllers/barrier_controller.dart';
import '../models/barrier_models.dart';
import '../theme/barrier_theme.dart';

/// Reads the LOG characteristic (CSV) and shows it as a filterable table.
class EventLogScreen extends StatefulWidget {
  const EventLogScreen({super.key});

  @override
  State<EventLogScreen> createState() => _EventLogScreenState();
}

class _EventLogScreenState extends State<EventLogScreen> {
  List<LogEntry> _rows = [];
  final Set<String> _filter = {};
  bool _loading = true;
  String? _error;

  static const _known = ['ENTRY', 'EXIT', 'TIMEOUT', 'FAULT_STALL', 'TAMPER', 'OCC_BLOCK', 'AUTHFAIL', 'LOCKOUT', 'BOOT'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await context.read<BarrierController>().fetchLogs();
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<LogEntry> get _visible => _filter.isEmpty ? _rows : _rows.where((r) => _filter.contains(r.event)).toList();

  Future<void> _export() async {
    final csv = LogEntry.toCsv(_visible);
    final slot = context.read<BarrierController>().slotName.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: csv));
    String msg = 'CSV copied to clipboard (${_visible.length} rows).';
    if (!kIsWeb) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final f = File('${dir.path}/parkintoday_log_${slot.isEmpty ? 'bot' : slot}_'
            '${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv');
        await f.writeAsString(csv);
        msg = 'Saved ${f.path} and copied to clipboard.';
      } catch (_) {}
    }
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  Color _eventColor(String e) {
    switch (e) {
      case 'TIMEOUT':
      case 'FAULT_STALL':
      case 'TAMPER':
      case 'LOCKOUT':
        return BarrierColors.red;
      case 'OCC_BLOCK':
      case 'AUTHFAIL':
        return BarrierColors.amber;
      case 'ENTRY':
      case 'EXIT':
        return BarrierColors.green;
      default:
        return BarrierColors.slate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = {..._known.where((k) => _rows.any((r) => r.event == k)), ..._rows.map((r) => r.event)}.toList();
    final fmt = DateFormat('dd MMM HH:mm:ss');
    final rows = _visible;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event log'),
        actions: [
          IconButton(tooltip: 'Export CSV', onPressed: rows.isEmpty ? null : _export, icon: const Icon(Icons.ios_share_rounded)),
          IconButton(tooltip: 'Reload', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: Column(children: [
        if (events.isNotEmpty)
          SizedBox(
            height: 56,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), children: [
              for (final e in events)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(e),
                    selected: _filter.contains(e),
                    onSelected: (v) => setState(() => v ? _filter.add(e) : _filter.remove(e)),
                  ),
                ),
            ]),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
                  : rows.isEmpty
                      ? const Center(child: Text('No events.'))
                      : ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final r = rows[i];
                            final c = _eventColor(r.event);
                            return ListTile(
                              minVerticalPadding: 12,
                              leading: SizedBox(
                                width: 48,
                                child: Text('#${r.seq}', style: BarrierTheme.mono(size: 13)),
                              ),
                              title: Text(r.event, style: TextStyle(color: c, fontWeight: FontWeight.w800)),
                              subtitle: Text(r.time == null ? 'epoch ${r.epoch}' : fmt.format(r.time!),
                                  style: BarrierTheme.mono(size: 13)),
                              trailing: Text(r.uid, style: BarrierTheme.mono(size: 13)),
                            );
                          },
                        ),
        ),
      ]),
    );
  }
}
