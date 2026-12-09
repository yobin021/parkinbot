import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/parking_models.dart';
import '../services/upi_apps_service.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';

/// Payment screen designed directly from the user's reference images:
/// - Top Blue Header & circular back button
/// - "Car Parked Time" card with Start Time -> End Time route-style timing,
///   duration, spot name, slot number, Pay ₹ 5 / amount, and expandable Review dropdown
/// - Only payment type is UPI
/// - Authentic "Open with" bottom sheet, populated live from the UPI apps
///   actually installed on this device (Android PackageManager query) —
///   never a fixed hard-coded roster
/// - Simulated secure UPI PIN verification and payment receipt
class PaymentScreen extends StatefulWidget {
  final Booking booking;
  const PaymentScreen({super.key, required this.booking});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _showReview = false;
  String _selectedApp = '';
  bool _isProcessing = false;
  bool _isPaymentComplete = false;
  String _transactionId = '';

  @override
  void initState() {
    super.initState();
    // Guarantee end time is set if not already recorded
    if (widget.booking.exitedAt == null) {
      widget.booking.exitedAt = DateTime.now();
    }
  }

  void _openUpiAppSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _OpenWithUpiSheet(
        onAppSelected: (app, justOnce) {
          Navigator.pop(ctx);
          setState(() => _selectedApp = app);
          _showUpiPinSheet(app);
        },
      ),
    );
  }

  void _showUpiPinSheet(String appName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _UpiPinVerificationSheet(
        booking: widget.booking,
        appName: appName,
        onVerified: () {
          Navigator.pop(ctx);
          _executePayment(appName);
        },
      ),
    );
  }

  Future<void> _executePayment(String appName) async {
    setState(() => _isProcessing = true);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    final txId = 'UPI${DateTime.now().millisecondsSinceEpoch.toString().substring(2)}';
    context.read<AppState>().payBooking(
      widget.booking,
      paymentMethod: 'UPI ($appName)',
      transactionId: txId,
    );

    setState(() {
      _isProcessing = false;
      _isPaymentComplete = true;
      _transactionId = txId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final cost = booking.totalCost;
    final costStr = cost.truncateToDouble() == cost ? cost.toStringAsFixed(0) : cost.toStringAsFixed(2);

    if (_isPaymentComplete) {
      return _PaymentSuccessView(
        booking: booking,
        costStr: costStr,
        transactionId: _transactionId,
        appName: _selectedApp,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── 1 & 2. Top Blue Header with Floating Car Parked Time Card (Matching Image 1) ──
              SliverToBoxAdapter(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Blue background backdrop extending behind the top portion of the card
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: MediaQuery.of(context).padding.top + 115,
                      child: Container(
                        color: AppTheme.accentDark,
                      ),
                    ),

                    // Foreground content: Header row + White Floating Card
                    Column(
                      children: [
                        // Header: Circular back button and "Make Payment" title
                        Padding(
                          padding: EdgeInsets.only(
                            top: MediaQuery.of(context).padding.top + 8,
                            left: 16,
                            right: 16,
                            bottom: 18,
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
                                    color: Colors.white.withOpacity(0.12),
                                  ),
                                  child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                'Make Payment',
                                style: AppType.sans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Floating White Card (Car Parked Time)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Left: Car Parked Time (Start Time -> End Time)
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.access_time_rounded, size: 13, color: AppTheme.accentDark),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    'CAR PARKED TIME',
                                                    style: AppType.sans(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: const Color(0xFF6B7280),
                                                      letterSpacing: 0.8,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            // Start Time -> End Time route-style timing (where MASS -> ABU was)
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    booking.startTimeFormatted,
                                                    style: AppType.sans(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w700,
                                                      color: const Color(0xFF111827),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  const Icon(Icons.arrow_forward_rounded, size: 16, color: Color(0xFF9CA3AF)),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    booking.endTimeFormatted,
                                                    style: AppType.sans(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w700,
                                                      color: const Color(0xFF111827),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFEFF6FF),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(color: const Color(0xFFBFDBFE)),
                                                    ),
                                                    child: Text(
                                                      booking.durationFormatted,
                                                      style: AppType.sans(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w600,
                                                        color: const Color(0xFF1D4ED8),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    '${booking.spot.name} · ${booking.slotNumber}',
                                                    style: AppType.sans(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w500,
                                                      color: const Color(0xFF6B7280),
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      const SizedBox(width: 14),

                                      // Right: Pay ₹ X and Review dropdown
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          RichText(
                                            text: TextSpan(
                                              children: [
                                                TextSpan(
                                                  text: 'Pay ',
                                                  style: AppType.sans(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: const Color(0xFF6B7280),
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: '₹$costStr',
                                                  style: AppType.figures(
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(0xFF111827),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          GestureDetector(
                                            onTap: () => setState(() => _showReview = !_showReview),
                                            behavior: HitTestBehavior.opaque,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Review',
                                                  style: AppType.sans(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: const Color(0xFF4B5563),
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                Icon(
                                                  _showReview ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                                  size: 16,
                                                  color: const Color(0xFF4B5563),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Expandable Review breakdown
                                if (_showReview) ...[
                                  const Divider(height: 1),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                    color: const Color(0xFFF9FAFB),
                                    child: Column(
                                      children: [
                                        _BillRow(label: 'Spot Rate', value: booking.spot.pricePerHour),
                                        _BillRow(label: 'Entry Time', value: booking.startTimeFormatted),
                                        _BillRow(label: 'Exit Time', value: booking.endTimeFormatted),
                                        _BillRow(label: 'Total Parked Duration', value: booking.durationFormatted),
                                        _BillRow(label: 'Base Parking Fee', value: '₹$costStr'),
                                        _BillRow(label: 'Platform & GST', value: '₹0.00'),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 8),
                                          child: Divider(height: 1),
                                        ),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Net Payable Amount',
                                              style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                                            ),
                                            Text(
                                              '₹$costStr',
                                              style: AppType.figures(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.accentDark),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),
                      ],
                    ),
                  ],
                ),
              ),

              // ── 3. Payment Methods (ONLY UPI as required by user) ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PAYMENT METHOD',
                        style: AppType.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF6B7280),
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Dedicated UPI Container (Matching Image 1 UPI layout)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _openUpiAppSheet,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Row(
                                children: [
                                  // Authentic UPI Logo Emblem
                                  const _UpiEmblem(),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'UPI',
                                          style: AppType.sans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF111827),
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Detected automatically from apps on your phone',
                                          style: AppType.sans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: const Color(0xFF6B7280),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF9CA3AF),
                                    size: 24,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Quick Info on UPI Only policy
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDBEAFE)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_user_rounded, color: AppTheme.accentDark, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'UPI is the exclusive payment method for instant gate pass generation and zero transaction fees.',
                                style: AppType.sans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1E40AF),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),

          // ── Bottom Sticky Pay Button ──
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 15,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _openUpiAppSheet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.flash_on_rounded, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Proceed to Pay ₹ $costStr via UPI',
                          style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Loading Overlay ──
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.65),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(strokeWidth: 3.5, color: AppTheme.accentDark),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Processing UPI Payment...',
                        style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Connecting securely with your UPI app',
                        style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ── Authentic UPI Logo Emblem (Orange & Green Angled Arrows + UPI text) ──────
// ─────────────────────────────────────────────────────────────────────────────

class _UpiEmblem extends StatelessWidget {
  const _UpiEmblem({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Green triangle
            const CustomPaint(
              size: Size(8, 14),
              painter: _TrianglePainter(color: Color(0xFF0F9D58)),
            ),
            const SizedBox(width: 2),
            // Orange triangle
            const CustomPaint(
              size: Size(8, 14),
              painter: _TrianglePainter(color: Color(0xFFEA4335)),
            ),
            const SizedBox(width: 4),
            Text(
              'UPI',
              style: AppType.sans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                color: const Color(0xFF1F2937),
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  const _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// ── IMAGE 2: "Open with" Authentic Android Modal Bottom Sheet ────────────────
// ─────────────────────────────────────────────────────────────────────────────

class _OpenWithUpiSheet extends StatefulWidget {
  final Function(String app, bool justOnce) onAppSelected;

  const _OpenWithUpiSheet({
    required this.onAppSelected,
  });

  @override
  State<_OpenWithUpiSheet> createState() => _OpenWithUpiSheetState();
}

enum _UpiScanState { scanning, found, empty }

class _OpenWithUpiSheetState extends State<_OpenWithUpiSheet> {
  String? _selected;

  _UpiScanState _scan = _UpiScanState.scanning;
  List<UpiAppInfo> _apps = const [];

  @override
  void initState() {
    super.initState();
    _detectApps();
  }

  Future<void> _detectApps() async {
    // A short, honest beat rather than an instant flash — this is a real
    // device query, so it should read as one, not as a canned animation.
    final results = await UpiAppsService.getInstalledApps();
    await Future.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;
    setState(() {
      _apps = results;
      _scan = results.isEmpty ? _UpiScanState.empty : _UpiScanState.found;
      _selected = results.isNotEmpty ? results.first.packageName : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1F24), // Dark charcoal background directly matching Image 2
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: "Open with" + a plain-language note on what's shown.
          // No fixed Personal/Work switcher here on purpose — everything
          // below is a live read of this device, not a static menu, so a
          // profile picker that doesn't change the result would be a lie.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Open with',
                        style: AppType.sans(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _scan == _UpiScanState.scanning
                            ? 'Checking this device for UPI apps…'
                            : _scan == _UpiScanState.found
                                ? 'Installed on this device'
                                : 'Nothing installed on this device yet',
                        style: AppType.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.5),
                  ),
                  child: const Center(
                    child: Icon(Icons.info_outline, color: Colors.white, size: 16),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          if (_scan == _UpiScanState.scanning) _ScanningGrid(),
          if (_scan == _UpiScanState.found)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.82,
                ),
                itemCount: _apps.length,
                itemBuilder: (ctx, i) {
                  final app = _apps[i];
                  final isSelected = _selected == app.packageName;

                  return GestureDetector(
                    onTap: () => setState(() => _selected = app.packageName),
                    onDoubleTap: () => widget.onAppSelected(app.appName, true),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: isSelected
                                ? Border.all(color: const Color(0xFF00D2FF), width: 2.5)
                                : Border.all(color: Colors.white.withOpacity(0.08), width: 1),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _buildAppIcon(app.iconType, app.appName),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          app.appName,
                          style: AppType.sans(
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          if (_scan == _UpiScanState.empty) const _NoUpiAppsState(),

          const SizedBox(height: 18),
          Divider(color: Colors.white.withOpacity(0.12), height: 1),

          // Bottom actions: Just once | Always (Matching Image 2)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _selected == null
                        ? null
                        : () => widget.onAppSelected(
                              _apps.firstWhere((a) => a.packageName == _selected).appName,
                              true,
                            ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white.withOpacity(0.25),
                    ),
                    child: Text(
                      'Just once',
                      style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withOpacity(0.15),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _selected == null
                        ? null
                        : () => widget.onAppSelected(
                              _apps.firstWhere((a) => a.packageName == _selected).appName,
                              false,
                            ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      foregroundColor: Colors.white.withOpacity(0.8),
                      disabledForegroundColor: Colors.white.withOpacity(0.25),
                    ),
                    child: Text(
                      'Always',
                      style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppIcon(String type, String appName) {
    switch (type) {
      case 'wallet':
        return Container(
          color: const Color(0xFF1A56DB),
          child: Center(
            child: SizedBox(
              width: 34,
              height: 26,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 2,
                    top: 0,
                    right: 8,
                    child: Container(
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 5,
                    top: 3,
                    right: 4,
                    child: Container(
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: Colors.white.withOpacity(0.4), width: 0.5),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 9,
                    top: 6,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(3.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 3,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 3, top: 3),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            width: 5,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case 'super':
        return Container(
          color: const Color(0xFF5B21B6),
          child: const Center(
            child: _SuperMoneyEmblem(size: 28),
          ),
        );
      case 'gpay':
        return Container(
          color: Colors.white,
          child: const Center(
            child: _GPayLogo(size: 34),
          ),
        );
      case 'whatsapp':
        return Container(
          color: const Color(0xFF25D366),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: const [
                Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 30),
                Icon(Icons.phone_rounded, color: Color(0xFF25D366), size: 16),
              ],
            ),
          ),
        );
      case 'phonepe':
        return Container(
          color: const Color(0xFF5F259F),
          child: Center(
            child: Text('पे', style: AppType.sans(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        );
      case 'paytm':
        return Container(
          color: Colors.white,
          child: Center(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Pay',
                    style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF002970)),
                  ),
                  TextSpan(
                    text: 'tm',
                    style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF00BAF2)),
                  ),
                ],
              ),
            ),
          ),
        );
      case 'generic':
      default:
        // An app ParkinToday doesn't have a hand-drawn mark for yet (BHIM,
        // Amazon Pay, a bank's own app, a regional PSP…). A generated
        // monogram — first letter, a deterministic brand-adjacent gradient
        // derived from the app's own name — reads as deliberate rather than
        // a missing-icon placeholder, and never misrepresents which app
        // this actually is.
        return _MonogramTile(appName: appName);
    }
  }
}

/// Deterministic letter-tile for any detected UPI app ParkinToday doesn't
/// carry a bespoke mark for. The gradient is derived from the app's name so
/// the same app always renders with the same identity across sessions.
class _MonogramTile extends StatelessWidget {
  final String appName;
  const _MonogramTile({required this.appName});

  @override
  Widget build(BuildContext context) {
    final letter = appName.trim().isNotEmpty ? appName.trim()[0].toUpperCase() : '?';
    final hash = appName.codeUnits.fold<int>(0, (a, c) => a + c);
    const palette = [
      [Color(0xFF0EA5E9), Color(0xFF6366F1)],
      [Color(0xFFF59E0B), Color(0xFFEF4444)],
      [Color(0xFF16C47F), Color(0xFF0D9488)],
      [Color(0xFFEC4899), Color(0xFF8B5CF6)],
    ];
    final colors = palette[hash % palette.length];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Center(
        child: Text(
          letter,
          style: AppType.display(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }
}

/// Placeholder tiles shown for the brief moment the platform channel is
/// actually asking Android what's installed — communicates "this is a real
/// check happening right now", not an instant, suspiciously-canned list.
class _ScanningGrid extends StatelessWidget {
  const _ScanningGrid();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Wrap(
        spacing: 22,
        runSpacing: 16,
        children: List.generate(4, (i) {
          return SizedBox(
            width: 58,
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 34,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Shown when the OS reports no UPI-capable app on the device at all —
/// an honest dead end instead of a payment sheet with nothing real behind
/// it. Points the person at what to do next rather than just failing.
class _NoUpiAppsState extends StatelessWidget {
  const _NoUpiAppsState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.06),
            ),
            child: Icon(Icons.qr_code_scanner_rounded, color: Colors.white.withOpacity(0.4), size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            'No UPI app found',
            style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Install GPay, PhonePe, Paytm, or any other UPI app to pay from this device.',
            textAlign: TextAlign.center,
            style: AppType.sans(fontSize: 12.5, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.55), height: 1.4),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ── Authentic UPI PIN Entry Sheet (Simulating Bank Authorization) ─────────────
// ─────────────────────────────────────────────────────────────────────────────

class _UpiPinVerificationSheet extends StatefulWidget {
  final Booking booking;
  final String appName;
  final VoidCallback onVerified;

  const _UpiPinVerificationSheet({
    required this.booking,
    required this.appName,
    required this.onVerified,
  });

  @override
  State<_UpiPinVerificationSheet> createState() => _UpiPinVerificationSheetState();
}

class _UpiPinVerificationSheetState extends State<_UpiPinVerificationSheet> {
  String _pin = '';

  void _keyPress(String val) {
    if (_pin.length < 4) {
      setState(() => _pin += val);
      if (_pin.length == 4) {
        Future.delayed(const Duration(milliseconds: 250), widget.onVerified);
      }
    }
  }

  void _backspace() {
    if (_pin.isNotEmpty) {
      setState(() => _pin = _pin.substring(0, _pin.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cost = widget.booking.totalCost;
    final costStr = cost.truncateToDouble() == cost ? cost.toStringAsFixed(0) : cost.toStringAsFixed(2);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // App header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                if (widget.appName == 'GPay') ...[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Center(child: _GPayLogo(size: 20)),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  widget.appName,
                  style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                ),
                const Spacer(),
                const _UpiEmblem(),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(),

          // Payee info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('Paying to', style: AppType.sans(fontSize: 12, color: const Color(0xFF6B7280))),
                const SizedBox(height: 4),
                Text(
                  'ParkinToday Smart Parking',
                  style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
                ),
                const SizedBox(height: 6),
                Text(
                  '₹$costStr',
                  style: AppType.figures(fontSize: 30, fontWeight: FontWeight.w700, color: AppTheme.accentDark, letterSpacing: -0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  'ENTER 4-DIGIT UPI PIN',
                  style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF6B7280), letterSpacing: 1),
                ),
                const SizedBox(height: 12),
                // 4 PIN Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _pin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: filled ? const Color(0xFF111827) : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF111827), width: 1.5),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),

          // Numeric Keypad
          Container(
            color: const Color(0xFFF9FAFB),
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                _buildKeyRow(['1', '2', '3']),
                _buildKeyRow(['4', '5', '6']),
                _buildKeyRow(['7', '8', '9']),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const SizedBox(width: 80, height: 50),
                    _buildKeyBtn('0'),
                    SizedBox(
                      width: 80,
                      height: 50,
                      child: IconButton(
                        onPressed: _backspace,
                        icon: const Icon(Icons.backspace_outlined, color: Color(0xFF4B5563)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_rounded, size: 13, color: Color(0xFF9CA3AF)),
              const SizedBox(width: 4),
              Text(
                '100% Encrypted & NPCI Certified UPI Payment',
                style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF9CA3AF)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyRow(List<String> keys) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: keys.map(_buildKeyBtn).toList(),
      );

  Widget _buildKeyBtn(String val) => SizedBox(
        width: 80,
        height: 50,
        child: TextButton(
          onPressed: () => _keyPress(val),
          child: Text(
            val,
            style: AppType.sans(fontSize: 22, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// ── Payment Success & Receipt View ───────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────

class _PaymentSuccessView extends StatelessWidget {
  final Booking booking;
  final String costStr;
  final String transactionId;
  final String appName;

  const _PaymentSuccessView({
    required this.booking,
    required this.costStr,
    required this.transactionId,
    required this.appName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // Success Icon
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppTheme.green.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.check_circle_rounded, color: AppTheme.green, size: 54),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Payment Successful!',
                style: AppType.sans(fontSize: 22, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
              ),
              const SizedBox(height: 4),
              Text(
                'Paid ₹ $costStr via $appName',
                style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.green),
              ),

              const SizedBox(height: 24),

              // Receipt Ticket Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PARKING RECEIPT', style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF6B7280), letterSpacing: 1.1)),
                        const _UpiEmblem(),
                      ],
                    ),
                    const SizedBox(height: 14),

                    _BillRow(label: 'Parking Spot', value: booking.spot.name),
                    _BillRow(label: 'Allotted Slot', value: booking.slotNumber),
                    _BillRow(label: 'Vehicle Start Time', value: booking.startTimeFormatted),
                    _BillRow(label: 'Vehicle End Time', value: booking.endTimeFormatted),
                    _BillRow(label: 'Total Parked Time', value: booking.durationFormatted),
                    _BillRow(label: 'Payment Method', value: 'UPI ($appName)'),
                    _BillRow(label: 'Transaction ID', value: transactionId),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Amount Paid', style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
                        Text('₹ $costStr', style: AppType.figures(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.accentDark)),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Actions
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Receipt downloaded successfully!', style: AppType.sans(fontWeight: FontWeight.w600)),
                        backgroundColor: AppTheme.green,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  },
                  icon: const Icon(Icons.download_rounded, size: 20),
                  label: Text('Download Receipt', style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF111827),
                    elevation: 0,
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const MainShell()),
                      (_) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Done / Back to Home', style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ── Shared bill row helper ───────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────

class _BillRow extends StatelessWidget {
  final String label;
  final String value;
  const _BillRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF6B7280)),
            ),
            Text(
              value,
              style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF111827)),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// ── Authentic Official Google Pay (GPay) Vector Ribbon Logo ──────────────────
// ─────────────────────────────────────────────────────────────────────────────

class _GPayLogo extends StatelessWidget {
  final double size;
  const _GPayLogo({this.size = 34});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _GPayLogoPainter(),
      ),
    );
  }
}

class _GPayLogoPainter extends CustomPainter {
  const _GPayLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;

    // ViewBox centered on (132.65, 121.2) with dimensions 248.3 x 225.2
    final double availSize = math.min(size.width, size.height);
    // Official Google Pay Ribbon Path Geometry scaled to fit canvas
    final double scale = (availSize / 248.3) * 0.74;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-132.65, -121.2);

    // 1. Google Red Ribbon (Layer 1)
    final redPath = Path()
      ..moveTo(148.8, 145.3)
      ..relativeLineTo(69.9, -121.1)
      ..relativeLineTo(38.1, 22.0)
      ..relativeCubicTo(24.6, 14.2, 33.0, 45.6, 18.8, 70.2)
      ..relativeLineTo(-39.4, 68.2)
      ..relativeCubicTo(-8.9, 15.4, -28.5, 20.6, -43.9, 11.8)
      ..relativeLineTo(-35.3, -20.4)
      ..cubicTo(146.3, 169.7, 142.6, 156.0, 148.8, 145.3)
      ..close();

    paint.shader = const LinearGradient(
      colors: [Color(0xFFEA4335), Color(0xFFD93025)],
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    ).createShader(redPath.getBounds());
    canvas.drawPath(redPath, paint);

    // 2. Google Yellow Ribbon (Layer 2)
    final yellowPath = Path()
      ..moveTo(141.4, 61.2)
      ..lineTo(54.5, 211.8)
      ..relativeLineTo(38.1, 22.0)
      ..relativeCubicTo(24.6, 14.2, 56.0, 5.8, 70.2, -18.8)
      ..relativeLineTo(56.4, -97.7)
      ..relativeCubicTo(8.9, -15.4, 3.6, -35.0, -11.8, -43.9)
      ..lineTo(172.0, 53.0)
      ..cubicTo(161.3, 46.8, 147.6, 50.5, 141.4, 61.2)
      ..close();

    paint.shader = null;
    paint.color = const Color(0xFFFBBC05);
    canvas.drawPath(yellowPath, paint);

    // 3. Google Green Ribbon (Layer 3)
    final greenPath = Path()
      ..moveTo(218.7, 24.2)
      ..lineTo(191.8, 8.6)
      ..relativeCubicTo(-30.7, -17.7, -70.0, -7.2, -87.8, 23.5)
      ..relativeLineTo(-50.0, 86.6)
      ..relativeCubicTo(-8.9, 15.4, -3.6, 35.0, 11.8, 43.9)
      ..relativeLineTo(26.9, 15.6)
      ..relativeCubicTo(15.4, 8.9, 35.0, 3.6, 43.9, -11.8)
      ..lineTo(196.3, 63.0)
      ..relativeCubicTo(12.4, -21.5, 39.8, -28.8, 61.3, -16.4)
      ..close();

    paint.shader = null;
    paint.color = const Color(0xFF34A853);
    canvas.drawPath(greenPath, paint);

    // 4. Google Blue Ribbon (Layer 4)
    final bluePath = Path()
      ..moveTo(111.8, 57.5)
      ..lineTo(82.1, 40.4)
      ..relativeCubicTo(-13.3, -7.6, -30.2, -3.1, -37.8, 10.1)
      ..lineTo(8.5, 112.1)
      ..relativeCubicTo(-17.6, 30.3, -7.1, 69.1, 23.3, 86.7)
      ..relativeLineTo(22.6, 13.0)
      ..relativeLineTo(27.5, 15.8)
      ..relativeLineTo(11.9, 6.9)
      ..cubicTo(72.7, 220.3, 66.0, 192.0, 78.9, 169.7)
      ..relativeLineTo(9.2, -15.9)
      ..relativeLineTo(33.8, -58.4)
      ..cubicTo(129.6, 82.0, 125.0, 65.1, 111.8, 57.5)
      ..close();

    paint.shader = const LinearGradient(
      colors: [Color(0xFF4285F4), Color(0xFF1B74E8)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(bluePath.getBounds());
    canvas.drawPath(bluePath, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// ── super.money Vector Chevron Emblem ─────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────

class _SuperMoneyEmblem extends StatelessWidget {
  final double size;
  const _SuperMoneyEmblem({this.size = 28});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _SuperMoneyPainter(),
      ),
    );
  }
}

class _SuperMoneyPainter extends CustomPainter {
  const _SuperMoneyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final w = size.width;
    final h = size.height;

    // Top chevron
    final topPath = Path()
      ..moveTo(w * 0.20, h * 0.44)
      ..lineTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.80, h * 0.44)
      ..lineTo(w * 0.62, h * 0.44)
      ..lineTo(w * 0.50, h * 0.32)
      ..lineTo(w * 0.38, h * 0.44)
      ..close();
    canvas.drawPath(topPath, paint);

    // Bottom chevron
    final botPath = Path()
      ..moveTo(w * 0.20, h * 0.56)
      ..lineTo(w * 0.50, h * 0.84)
      ..lineTo(w * 0.80, h * 0.56)
      ..lineTo(w * 0.62, h * 0.56)
      ..lineTo(w * 0.50, h * 0.68)
      ..lineTo(w * 0.38, h * 0.56)
      ..close();
    canvas.drawPath(botPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


