import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/parking_models.dart';
import '../theme/app_theme.dart';
import '../widgets/arrival_countdown.dart';
import 'find_parking_screen.dart';
import 'navigation_screen.dart';
import 'payment_screen.dart';

// ── Brand Color Tokens (Matching Official Logo & Payment Screen) ──
const Color _brandBlue = AppTheme.accentDark;
const Color _brandBlueDark = Color(0xFF0052CC); // Deep royal blue
const Color _brandBlueSky = Color(0xFF0EA5E9); // Bright sky blue accent
const Color _brandCyan = Color(0xFF00D2FF); // Radiant cyan beacon from logo
const Color _brandBlueBg = Color(0xFFEFF6FF); // Soft blue surface tint
const Color _brandBlueBorder = Color(0xFFBFDBFE); // Soft blue border
const Color _brandBlueBorderSubtle = Color(0xFFDBEAFE); // Hairline blue border

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final active = appState.activeBooking;
    final past = appState.bookings.where((b) => b != active).toList();

    // Filter past bookings based on selected filter
    final filteredPast = past.where((b) {
      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'Active') return false; // Handled in active section
      if (_selectedFilter == 'Completed') return b.status == BookingStatus.completed;
      if (_selectedFilter == 'Cancelled') return b.status == BookingStatus.cancelled;
      return true;
    }).toList();

    final showActive = (_selectedFilter == 'All' || _selectedFilter == 'Active');
    final showHistory = (_selectedFilter == 'All' || _selectedFilter == 'Completed' || _selectedFilter == 'Cancelled');

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        children: [
          // ── Top Gradient Blue Header (Matching Logo & Payment Screen) ──
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_brandBlueDark, _brandBlue, _brandBlueSky],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Circular translucent back button
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.4), width: 1.5),
                              color: Colors.white.withOpacity(0.15),
                            ),
                            child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My Bookings',
                                style: AppType.sans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Track active & past parking sessions',
                                style: AppType.sans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withOpacity(0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Active status counter pill
                        if (active != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withOpacity(0.35)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: _brandCyan,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: _brandCyan,
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '1 Active',
                                  style: AppType.sans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Quick Filter Bar ──
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: ['All', 'Active', 'Completed', 'Cancelled'].map((f) {
                  final isSelected = _selectedFilter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedFilter = f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: isSelected ? _brandBlue : _brandBlueBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? _brandBlue : _brandBlueBorderSubtle,
                            width: 1.2,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: _brandBlue.withOpacity(0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          f,
                          style: AppType.sans(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected ? Colors.white : _brandBlue,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const Divider(height: 1, color: AppTheme.border),

          // ── Scrollable Body ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              physics: const BouncingScrollPhysics(),
              children: [
                // ── Active Booking Section ──
                if (showActive) ...[
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 16,
                        decoration: BoxDecoration(
                          color: _brandBlue,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ACTIVE BOOKING',
                        style: AppType.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _brandBlue,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Spacer(),
                      if (active != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: _brandBlueBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: _brandBlueBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: _brandBlue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'LIVE',
                                style: AppType.sans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _brandBlue,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (active != null)
                    _ActiveBookingCard(booking: active)
                  else
                    const _EmptyState(
                      icon: Icons.local_parking_rounded,
                      label: 'No active booking',
                      subtitle: 'Find and reserve a slot near your destination',
                      showCta: true,
                    ),
                  const SizedBox(height: 28),
                ],

                // ── History Section ──
                if (showHistory) ...[
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 16,
                        decoration: BoxDecoration(
                          color: _brandBlue,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'PAST BOOKINGS',
                        style: AppType.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _brandBlue,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${filteredPast.length} recorded',
                        style: AppType.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.text3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (filteredPast.isEmpty)
                    const _EmptyState(
                      icon: Icons.history_rounded,
                      label: 'No past bookings found',
                      subtitle: 'Your completed parking sessions will appear here',
                      showCta: false,
                    )
                  else
                    ...filteredPast.map((b) => _PastBookingTile(booking: b)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool showCta;

  const _EmptyState({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.showCta = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _brandBlueBorderSubtle, width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _brandBlueBg,
                shape: BoxShape.circle,
                border: Border.all(color: _brandBlueBorder),
              ),
              child: Icon(icon, size: 28, color: _brandBlue),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: AppType.sans(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.text1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppType.sans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppTheme.text3,
              ),
            ),
            if (showCta) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FindParkingScreen()),
                ),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text(
                  'Find Parking Spots',
                  style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brandBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ],
        ),
      );
}

class _ActiveBookingCard extends StatelessWidget {
  final Booking booking;
  const _ActiveBookingCard({required this.booking});

  String _statusLabel() {
    switch (booking.status) {
      case BookingStatus.awaitingArrival:
        return 'Awaiting Arrival';
      case BookingStatus.active:
        return 'In Progress';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }

  @override
  Widget build(BuildContext context) {
    final awaiting = booking.status == BookingStatus.awaitingArrival;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _brandBlueBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _brandBlue.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Gradient Header (Deep Royal Blue to Electric Blue) ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_brandBlueDark, _brandBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: _brandCyan,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _brandCyan,
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _statusLabel(),
                      style: AppType.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Text(
                    '#${booking.id}',
                    style: AppType.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.spot.name,
                  style: AppType.sans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text1,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 15, color: _brandBlue),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        booking.spot.address,
                        style: AppType.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.text2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: AppTheme.border),
                ),

                Row(
                  children: [
                    Expanded(
                      child: _InfoCol(
                        label: 'Allotted Slot',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _brandBlueBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _brandBlueBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_parking_rounded, size: 14, color: _brandBlue),
                              const SizedBox(width: 4),
                              Text(
                                booking.slotNumber,
                                style: AppType.sans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _brandBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _InfoCol(
                        label: 'Rate',
                        child: Text(
                          booking.spot.pricePerHour,
                          style: AppType.sans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.text1,
                          ),
                        ),
                      ),
                    ),
                    if (booking.status == BookingStatus.active)
                      Expanded(
                        child: _InfoCol(
                          label: 'Start Time',
                          child: Text(
                            booking.startTimeFormatted,
                            style: AppType.sans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.text1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Live Brand-Blue Elapsed Parking Timer
                if (booking.status == BookingStatus.active) ...[
                  const SizedBox(height: 16),
                  _ParkingTimer(booking: booking),
                ],

                if (awaiting) ...[
                  const SizedBox(height: 20),
                  ArrivalCountdown(booking: booking),
                ],

                const SizedBox(height: 20),

                if (awaiting) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => NavigationScreen(booking: booking)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brandBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        shadowColor: _brandBlue.withOpacity(0.3),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.navigation_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Navigate to Slot',
                            style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      onPressed: () => context.read<AppState>().cancelBooking(booking),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.red),
                      child: Text(
                        'Cancel Booking',
                        style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ] else if (booking.status == BookingStatus.active) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {
                        context.read<AppState>().completeBooking(booking);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PaymentScreen(booking: booking)),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brandBlue,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: _brandBlue.withOpacity(0.35),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.directions_car_filled_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Take Vehicle Out & Pay',
                            style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brandBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.qr_code_2_rounded, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'Show Entry Ticket',
                            style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _PastBookingTile extends StatelessWidget {
  final Booking booking;
  const _PastBookingTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    final cancelled = booking.status == BookingStatus.cancelled;
    final isCompleted = booking.status == BookingStatus.completed;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cancelled ? AppTheme.border : _brandBlueBorderSubtle,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: cancelled ? AppTheme.red.withOpacity(0.08) : _brandBlueBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cancelled ? AppTheme.red.withOpacity(0.2) : _brandBlueBorderSubtle,
              ),
            ),
            child: Icon(
              cancelled ? Icons.close_rounded : Icons.check_circle_rounded,
              color: cancelled ? AppTheme.red : _brandBlue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.spot.name,
                  style: AppType.sans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.text1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  cancelled ? 'Cancelled — arrival window expired' : 'Completed',
                  style: AppType.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cancelled ? AppTheme.red : _brandBlue,
                  ),
                ),
                if (isCompleted) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${booking.startTimeFormatted} → ${booking.endTimeFormatted} · ${booking.durationFormatted}',
                    style: AppType.sans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.text2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _brandBlueBg,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: _brandBlueBorder),
                        ),
                        child: Text(
                          booking.slotNumber,
                          style: AppType.sans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _brandBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _brandBlueBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          booking.paymentMethod ?? 'UPI',
                          style: AppType.sans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _brandBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '₹${booking.totalCost.toStringAsFixed(2)}',
                        style: AppType.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.text1,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Text(
            '#${booking.id}',
            style: AppType.sans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.text3,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCol extends StatelessWidget {
  final String label;
  final Widget child;

  const _InfoCol({
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppType.sans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.text3,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}

/// Live elapsed parking timer shown while the booking is active.
/// Styled in brand blue & cyan matching official logo.
class _ParkingTimer extends StatefulWidget {
  final Booking booking;
  const _ParkingTimer({required this.booking});

  @override
  State<_ParkingTimer> createState() => _ParkingTimerState();
}

class _ParkingTimerState extends State<_ParkingTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.booking.parkedDuration;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _brandBlueBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _brandBlueBorder, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _brandBlueBorder),
            ),
            child: const Icon(Icons.timer_rounded, color: _brandBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PARKING TIME',
                  style: AppType.sans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _brandBlue,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _fmt(d),
                  style: AppType.figures(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _brandBlueDark,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Current Cost',
                style: AppType.sans(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.text3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '₹${widget.booking.totalCost.toStringAsFixed(2)}',
                style: AppType.sans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _brandBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
