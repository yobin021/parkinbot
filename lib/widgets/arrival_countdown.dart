import 'dart:async';
import 'package:flutter/material.dart';
import '../models/parking_models.dart';
import '../theme/app_theme.dart';

/// Live 30-minute "arrive by" countdown shown on an active booking.
/// Ticks every second and reports back via [onExpired] once time runs out
/// (the booking itself is auto-cancelled by [AppState] independently, so
/// this widget stays purely presentational).
class ArrivalCountdown extends StatefulWidget {
  final Booking booking;
  final VoidCallback? onExpired;
  const ArrivalCountdown({super.key, required this.booking, this.onExpired});

  @override
  State<ArrivalCountdown> createState() => _ArrivalCountdownState();
}

class _ArrivalCountdownState extends State<ArrivalCountdown> {
  Timer? _timer;
  late Duration _remaining;
  bool _notifiedExpiry = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.booking.timeRemaining;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    final next = widget.booking.timeRemaining;
    setState(() => _remaining = next);
    if (next == Duration.zero && !_notifiedExpiry) {
      _notifiedExpiry = true;
      _timer?.cancel();
      widget.onExpired?.call();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.booking.isAwaitingArrival) return const SizedBox.shrink();

    final mm = _remaining.inMinutes.toString().padLeft(2, '0');
    final ss = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    final urgent = _remaining.inMinutes < 5;
    final tint = urgent ? AppTheme.red : AppTheme.accentDark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tint.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: tint.withOpacity(0.14), shape: BoxShape.circle),
            child: Icon(Icons.timer_rounded, color: tint, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Arrive within', style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.text2)),
                const SizedBox(height: 2),
                Text(
                  '$mm:$ss',
                  style: AppType.figures(fontSize: 22, fontWeight: FontWeight.w700, color: tint, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 92,
            child: Text(
              'or the slot auto-cancels',
              textAlign: TextAlign.end,
              style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.text3, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}
