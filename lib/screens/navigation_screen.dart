import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import '../models/app_state.dart';
import '../models/parking_models.dart';
import '../theme/app_theme.dart';
import '../widgets/arrival_countdown.dart';
import '../barrier/screens/bot_scan_screen.dart';
import 'payment_screen.dart';

/// Full in-app turn-by-turn style navigation screen shown right after a
/// booking is confirmed. No external Maps app is launched — the route and
/// the 30-minute arrival buffer both live on this one screen.
class NavigationScreen extends StatefulWidget {
  final Booking booking;
  const NavigationScreen({super.key, required this.booking});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final MapController _mapController = MapController();
  ll.LatLng? _userLatLng;
  StreamSubscription<Position>? _posSub;
  bool _fitted = false;
  List<ll.LatLng>? _routePoints;
  bool _routeLoading = false;

  ll.LatLng get _spotLatLng => ll.LatLng(widget.booking.spot.coords.latitude, widget.booking.spot.coords.longitude);

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );
      if (pos.latitude.isFinite && pos.longitude.isFinite) {
        if (mounted) setState(() => _userLatLng = ll.LatLng(pos.latitude, pos.longitude));
        _fitBounds();
        _fetchRoute();
      }
    } catch (_) {
      // fall back to centering on the spot only
    }

    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 15),
    ).listen((pos) {
      if (pos.latitude.isFinite && pos.longitude.isFinite) {
        if (mounted) setState(() => _userLatLng = ll.LatLng(pos.latitude, pos.longitude));
      }
    });
  }

  /// Fetches a real road-following route from the free OSRM public API and
  /// decodes the returned polyline into map points. Falls back to a straight
  /// line if the request fails (offline / no network).
  Future<void> _fetchRoute() async {
    final user = _userLatLng;
    if (user == null || _routeLoading) return;
    _routeLoading = true;

    final spot = _spotLatLng;
    // OSRM expects lon,lat order
    final url = 'https://router.project-osrm.org/route/v1/driving/'
        '${user.longitude},${user.latitude};${spot.longitude},${spot.latitude}'
        '?overview=full&geometries=polyline';

    try {
      final httpClient = HttpClient();
      final request = await httpClient.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 8));
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final json = jsonDecode(body) as Map<String, dynamic>;
        final routes = json['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final geometry = (routes.first as Map<String, dynamic>)['geometry'] as String;
          final points = _decodePolyline(geometry);
          if (points.length >= 2 && mounted) {
            setState(() => _routePoints = points);
          }
        }
      }
      httpClient.close();
    } catch (_) {
      // Network failure — keep the straight-line fallback
    } finally {
      _routeLoading = false;
    }
  }

  void _fitBounds() {
    if (_fitted || _userLatLng == null) return;
    final user = _userLatLng!;
    final spot = _spotLatLng;
    // Guard against invalid coordinates before fitting the camera
    if (!user.latitude.isFinite || !user.longitude.isFinite ||
        !spot.latitude.isFinite || !spot.longitude.isFinite) return;
    _fitted = true;
    final bounds = LatLngBounds.fromPoints([user, spot]);
    _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(64)));
  }

  void _recenter() {
    final target = _userLatLng ?? _spotLatLng;
    if (!target.latitude.isFinite || !target.longitude.isFinite) return;
    _mapController.move(target, 15.5);
  }

  @override
  void dispose() {
    _posSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final appState = context.watch<AppState>();
    // Keep re-reading the same booking instance from AppState so status
    // flips (arrived / cancelled) reflect live here too.
    final live = appState.bookings.firstWhere((b) => b.id == booking.id, orElse: () => booking);

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.card, shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.border, width: 1.5),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: AppTheme.text1, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Navigating to', style: AppType.sans(fontSize: 11, color: AppTheme.text3, fontWeight: FontWeight.w600)),
                        Text(
                          live.spot.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Map — fills ~3/4 of the remaining page ──
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _userLatLng ?? _spotLatLng,
                            initialZoom: 15,
                            minZoom: 5,
                            maxZoom: 19,
                            onMapReady: _fitBounds,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.parkintoday.app',
                              maxZoom: 19,
                              tileBuilder: (context, tileWidget, tile) => ColorFiltered(
                                colorFilter: const ColorFilter.matrix([
                                  0.28, 0.0, 0.0, 0.0, 20,
                                  0.0, 0.30, 0.0, 0.0, 20,
                                  0.0, 0.0, 0.40, 0.0, 35,
                                  0.0, 0.0, 0.0, 1.0, 0,
                                ]),
                                child: tileWidget,
                              ),
                            ),
                            if (_userLatLng != null)
                              PolylineLayer(polylines: [
                                // Route casing (dark outline) for a Google-Maps look
                                Polyline(
                                  points: _routePoints ?? [_userLatLng!, _spotLatLng],
                                  strokeWidth: 9,
                                  color: const Color(0xFF2B3A55),
                                  borderStrokeWidth: 2,
                                  borderColor: Colors.white,
                                ),
                                // Route fill (accent) on top
                                Polyline(
                                  points: _routePoints ?? [_userLatLng!, _spotLatLng],
                                  strokeWidth: 5,
                                  color: AppTheme.accent,
                                ),
                              ]),
                            MarkerLayer(markers: [
                              Marker(
                                point: _spotLatLng,
                                width: 46, height: 46,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: live.status == BookingStatus.active ? AppTheme.green : AppTheme.accentDark,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                    boxShadow: [BoxShadow(color: (live.status == BookingStatus.active ? AppTheme.green : AppTheme.accent).withOpacity(0.55), blurRadius: 14)],
                                  ),
                                  child: Icon(
                                    live.status == BookingStatus.active ? Icons.directions_car_filled_rounded : Icons.flag_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                              if (_userLatLng != null)
                                Marker(
                                  point: _userLatLng!,
                                  width: 26, height: 26,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppTheme.accent,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 3),
                                      boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.5), blurRadius: 8)],
                                    ),
                                  ),
                                ),
                            ]),
                          ],
                        ),
                      ),

                      // ── Buffer timer badge — top-right corner of the map ──
                      if (live.isAwaitingArrival)
                        Positioned(top: 12, right: 12, child: _MapCornerTimer(booking: live)),

                      // ── Recenter button ──
                      Positioned(
                        bottom: 12, right: 12,
                        child: GestureDetector(
                          onTap: _recenter,
                          child: Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: AppTheme.card, shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 8, offset: const Offset(0, 3))],
                            ),
                            child: const Icon(Icons.my_location_rounded, color: AppTheme.accentDark, size: 20),
                          ),
                        ),
                      ),

                      if (_userLatLng == null)
                        Positioned(
                          bottom: 12, left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: Colors.black.withOpacity(0.55), borderRadius: BorderRadius.circular(10)),
                            child: Text('Locating you…', style: AppType.sans(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom panel — Arrival window or Active Parking Session ──
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border, width: 1.5),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: live.isAwaitingArrival
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ArrivalCountdown(
                              booking: live,
                              onExpired: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Booking auto-cancelled — arrival window expired', style: AppType.sans(fontWeight: FontWeight.w600)),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: AppTheme.red,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            // Action to simulate or register reaching the slot immediately
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  context.read<AppState>().markArrived(live);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Reached ${live.spot.name}! Start time has begun.', style: AppType.sans(fontWeight: FontWeight.w600)),
                                      backgroundColor: AppTheme.green,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.where_to_vote_rounded, size: 20),
                                label: Text('I\'ve Reached Parking Slot', style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.green,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                context.read<AppState>().cancelBooking(live);
                                Navigator.pop(context);
                              },
                              style: TextButton.styleFrom(foregroundColor: AppTheme.red, minimumSize: const Size(0, 32)),
                              child: Text('Cancel Booking', style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        )
                      : _ActiveParkingLivePanel(booking: live),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live elapsed panel shown while the car is parked in the slot.
/// Displays Start Time, live elapsed timer, current amount, and 'Take Vehicle Out & Pay'.
class _ActiveParkingLivePanel extends StatefulWidget {
  final Booking booking;
  const _ActiveParkingLivePanel({required this.booking});

  @override
  State<_ActiveParkingLivePanel> createState() => _ActiveParkingLivePanelState();
}

class _ActiveParkingLivePanelState extends State<_ActiveParkingLivePanel> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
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
    final booking = widget.booking;
    final d = booking.parkedDuration;
    final cost = booking.totalCost;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status pill
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.green.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.green.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: AppTheme.green, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Car Parked in ${booking.slotNumber}',
                    style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.green),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              booking.spot.pricePerHour,
              style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.text2),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Session Stats Row: Start Time, Elapsed Time, Current Fee
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Start Time', style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.text3)),
                    const SizedBox(height: 2),
                    Text(
                      booking.startTimeFormatted,
                      style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.text1),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 30, color: AppTheme.border),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Parked Time', style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.text3)),
                      const SizedBox(height: 2),
                      Text(
                        _fmt(d),
                        style: AppType.figures(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.accentDark),
                      ),
                    ],
                  ),
                ),
              ),
              Container(width: 1, height: 30, color: AppTheme.border),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fee (Live)', style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.text3)),
                      const SizedBox(height: 2),
                      Text(
                        '₹${cost.toStringAsFixed(2)}',
                        style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.text1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Action: BLE Barrier Unlock
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(
              BotScanScreen.driverRoute(slotHint: booking.slotNumber),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentDark,
              foregroundColor: AppTheme.bg,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.lock_open, size: 20),
            label: Text('Open BLE Barrier Unlock (Slot ${booking.slotNumber})', style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 10),

        // Action: Take Vehicle Out & Pay
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () {
              context.read<AppState>().completeBooking(booking);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PaymentScreen(booking: booking)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0066FF), // Electric blue matching Image 1
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.directions_car_filled_rounded, size: 20),
                const SizedBox(width: 8),
                Text('Take Vehicle Out & Pay', style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact "MM:SS" badge overlaid on the map's top-right corner.
class _MapCornerTimer extends StatefulWidget {
  final Booking booking;
  const _MapCornerTimer({required this.booking});

  @override
  State<_MapCornerTimer> createState() => _MapCornerTimerState();
}

class _MapCornerTimerState extends State<_MapCornerTimer> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.booking.timeRemaining;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = widget.booking.timeRemaining);
    });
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
    final tint = urgent ? AppTheme.red : AppTheme.accentLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint, width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_rounded, color: tint, size: 16),
          const SizedBox(width: 6),
          Text('$mm:$ss', style: AppType.figures(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.5)),
        ],
      ),
    );
  }
}

/// Decodes a Google-encoded polyline string (as returned by OSRM with
/// `geometries=polyline`) into a list of [ll.LatLng] points.
List<ll.LatLng> _decodePolyline(String encoded) {
  final points = <ll.LatLng>[];
  int index = 0;
  final len = encoded.length;
  int lat = 0;
  int lng = 0;

  while (index < len) {
    int result = 0;
    int shift = 0;
    int b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lat += dlat;

    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lng += dlng;

    points.add(ll.LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}
