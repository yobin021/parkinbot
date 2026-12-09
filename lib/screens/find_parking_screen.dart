import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/parking_models.dart';
import '../theme/app_theme.dart';
import 'navigation_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;

class FindParkingScreen extends StatefulWidget {
  const FindParkingScreen({super.key});
  @override
  State<FindParkingScreen> createState() => _FindParkingScreenState();
}

class _FindParkingScreenState extends State<FindParkingScreen>
    with TickerProviderStateMixin {
  ParkingSpot? _selected;
  String _filter = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Map
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _positionStream;
  ll.LatLng? _userLatLng;
  bool _locationLoaded = false;

  // Pulse animation for user-dot
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  static const _defaultLatLng = ll.LatLng(13.060422, 80.249583); // Chennai Nungambakkam fallback

  // Offsets for demo parking markers around the user position
  static const _spotOffsets = [
    Offset(0.003, -0.004),
    Offset(-0.002, 0.005),
    Offset(0.005, 0.002),
    Offset(-0.004, -0.003),
  ];

  List<ParkingSpot> get _filtered {
    var list = mockParkingSpots;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((s) => s.name.toLowerCase().contains(q) || s.address.toLowerCase().contains(q)).toList();
    }
    if (_filter == 'Available') return list.where((s) => s.available > 0).toList();
    if (_filter == 'Covered') return list.where((s) => s.type == SpotType.covered).toList();
    if (_filter == 'Open') return list.where((s) => s.type == SpotType.open).toList();
    return list;
  }

  Color _statusColor(SpotStatus s) {
    switch (s) {
      case SpotStatus.available: return AppTheme.green;
      case SpotStatus.limited: return AppTheme.amber;
      case SpotStatus.full: return AppTheme.red;
    }
  }

  String _statusLabel(SpotStatus s) {
    switch (s) {
      case SpotStatus.available: return 'Available';
      case SpotStatus.limited: return 'Limited';
      case SpotStatus.full: return 'Full';
    }
  }

  @override
  void initState() {
    super.initState();
    // Pulse animation
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.4).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _startLiveLocation();
  }

  Future<void> _startLiveLocation() async {
    try {
      // Check / request permission
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) return;

      // Get immediate fix first
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _onNewPosition(pos);

      // Then subscribe to continuous updates
      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10, // update every 10 m
        ),
      ).listen(_onNewPosition);    } catch (e) {
      debugPrint('FindParking location error: $e');
    }
  }

  void _onNewPosition(Position pos) {
    // Guard against invalid GPS coordinates (NaN/Infinity) which crash flutter_map
    if (!pos.latitude.isFinite || !pos.longitude.isFinite) return;
    final latLng = ll.LatLng(pos.latitude, pos.longitude);
    if (mounted) {
      setState(() {
        _userLatLng = latLng;
        _locationLoaded = true;
      });
      // Animate map camera to new position (only snap on first fix)
      try {
        _mapController.move(latLng, 15.0);
      } catch (_) {}
    }
  }

  void _goToMyLocation() {
    final target = _userLatLng ?? _defaultLatLng;
    if (!target.latitude.isFinite || !target.longitude.isFinite) return;
    _mapController.move(target, 15.0);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _positionStream?.cancel();
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          // 1. Immersive Full-Screen Live Map (Background)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 130), // Safe offset below search header
              child: Stack(
                children: [
                  // ── The actual OSM map ──
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _userLatLng ?? _defaultLatLng,
                      initialZoom: 15.0,
                      minZoom: 5,
                      maxZoom: 19,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all,
                      ),
                    ),
                    children: [
                      // OpenStreetMap tiles — 100% free, no API key
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.parkintoday.app',
                        maxZoom: 19,
                        tileBuilder: (context, tileWidget, tile) {
                          // Dark-tint the tiles to match the app dark theme
                          return ColorFiltered(
                            colorFilter: const ColorFilter.matrix([
                              0.28, 0.0, 0.0, 0.0, 20,
                              0.0, 0.30, 0.0, 0.0, 20,
                              0.0, 0.0, 0.40, 0.0, 35,
                              0.0, 0.0, 0.0, 1.0, 0,
                            ]),
                            child: tileWidget,
                          );
                        },
                      ),

                      // ── Parking Spot Price Markers ──
                      MarkerLayer(
                        markers: [
                          ...mockParkingSpots.take(4).toList().asMap().entries.map((e) {
                            final i = e.key;
                            final s = e.value;
                            final base = _userLatLng ?? _defaultLatLng;
                            final lat = base.latitude + _spotOffsets[i].dx;
                            final lng = base.longitude + _spotOffsets[i].dy;
                            final isSel = _selected == s;
                            return Marker(
                              point: ll.LatLng(lat, lng),
                              width: 84,
                              height: 46,
                              child: GestureDetector(
                                onTap: () => setState(() => _selected = isSel ? null : s),
                                child: AnimatedScale(
                                  scale: isSel ? 1.2 : 1.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: isSel ? _statusColor(s.status) : const Color(0xFF1E293B),
                                          borderRadius: BorderRadius.circular(10),
                                          boxShadow: [
                                            BoxShadow(
                                              color: (isSel ? _statusColor(s.status) : Colors.black).withOpacity(0.45),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          '₹${s.priceNum.toStringAsFixed(0)}/hr',
                                          style: AppType.sans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      CustomPaint(
                                        size: const Size(12, 6),
                                        painter: _PinTailPainter(
                                          color: isSel ? _statusColor(s.status) : const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),

                      // ── Animated Pulsing User Location Dot ──
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _userLatLng ?? _defaultLatLng,
                            width: 60,
                            height: 60,
                            child: AnimatedBuilder(
                              animation: _pulseAnim,
                              builder: (_, __) => Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Outer pulse ring
                                  Container(
                                    width: 48 * _pulseAnim.value,
                                    height: 48 * _pulseAnim.value,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.accent.withOpacity(
                                        0.18 * (1.4 - _pulseAnim.value),
                                      ),
                                    ),
                                  ),
                                  // Inner accuracy ring
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.accent.withOpacity(0.25),
                                      border: Border.all(color: AppTheme.accent.withOpacity(0.5), width: 1.5),
                                    ),
                                  ),
                                  // Core dot
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.accent,
                                      border: Border.all(color: Colors.white, width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.accent.withOpacity(0.6),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // ── LIVE badge (top-left) ──
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _locationLoaded ? AppTheme.green : AppTheme.amber,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6, height: 6,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _locationLoaded ? 'GPS LIVE' : 'LOCATING…',
                            style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.8),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Spots nearby badge (top-right) ──
                  Positioned(
                    top: 12,
                    right: 58,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xDD1E293B),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3)),
                        ],
                      ),
                      child: Text(
                        '${mockParkingSpots.length} Spots Nearby',
                        style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),

                  // ── My Location FAB (top-right corner) ──
                  Positioned(
                    top: 8,
                    right: 12,
                    child: GestureDetector(
                      onTap: _goToMyLocation,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xEE1E293B),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withOpacity(0.12)),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: Icon(
                          _locationLoaded ? Icons.my_location_rounded : Icons.location_searching_rounded,
                          color: _locationLoaded ? AppTheme.accent : AppTheme.text2,
                          size: 20,
                        ),
                      ),
                    ),
                  ),

                  // ── OSM Attribution (required by OSM license) ──
                  Positioned(
                    bottom: 4,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: AppType.sans(fontSize: 10, color: Colors.white70),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Overlay Header (Top)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              color: AppTheme.card,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 12,
                left: 16, right: 16, bottom: 16,
              ),
              child: Column(children: [
                Row(children: [
                  GestureDetector(
                    onTap: () => Navigator.maybePop(context),
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.bg, 
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: AppTheme.text1, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Find Parking', 
                      style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(color: AppTheme.accent.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      const Icon(Icons.my_location_rounded, size: 14, color: AppTheme.accentDark),
                      const SizedBox(width: 4),
                      Text('Near me', style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.accentDark)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                // Search bar
                Container(
                  height: 52, padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.bg, 
                    borderRadius: BorderRadius.circular(16), 
                    border: Border.all(color: AppTheme.border, width: 1.5),
                  ),
                  child: Row(children: [
                    const Icon(Icons.search_rounded, color: AppTheme.text2, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val;
                          });
                        },
                        style: AppType.sans(fontSize: 14, color: AppTheme.text1, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: 'Search area, landmark…',
                          hintStyle: AppType.sans(fontSize: 14, color: AppTheme.text2, fontWeight: FontWeight.w500),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                        child: const Icon(Icons.close_rounded, color: AppTheme.text2, size: 20),
                      ),
                  ]),
                ),
              ]),
            ),
          ),

          // 3. Sliding Parking Details Sheet (Draggable bottom sheet)
          DraggableScrollableSheet(
            initialChildSize: 0.45,
            minChildSize: 0.25,
            maxChildSize: 0.85,
            builder: (BuildContext context, ScrollController scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, -5),
                    )
                  ],
                ),
                child: CustomScrollView(
                  controller: scrollController,
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          // Pull Handle Indicator
                          const SizedBox(height: 12),
                          Container(
                            width: 40,
                            height: 5,
                            decoration: BoxDecoration(
                              color: AppTheme.border,
                              borderRadius: BorderRadius.circular(2.5),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Filter chips (horizontal scrolling)
                          Container(
                            height: 40,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                children: ['All', 'Available', 'Covered', 'Open'].map((f) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () => setState(() => _filter = f),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: _filter == f ? AppTheme.accent : AppTheme.bg,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: _filter == f ? AppTheme.accent : AppTheme.border, width: 1.5),
                                      ),
                                      child: Text(
                                        f, 
                                        style: AppType.sans(
                                          fontSize: 12, 
                                          fontWeight: FontWeight.w700,
                                          color: _filter == f ? AppTheme.text1 : AppTheme.text2,
                                        ),
                                      ),
                                    ),
                                  ),
                                )).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Spots list view
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => _SpotCard(
                            spot: _filtered[i],
                            selected: _selected == _filtered[i],
                            statusColor: _statusColor(_filtered[i].status),
                            statusLabel: _statusLabel(_filtered[i].status),
                            onTap: () => setState(() => _selected = _filtered[i]),
                            onBook: () => _showBookingSheet(context, _filtered[i]),
                          ),
                          childCount: _filtered.length,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showBookingSheet(BuildContext ctx, ParkingSpot spot) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BookingSheet(spot: spot),
    );
  }
}

class _SpotCard extends StatelessWidget {
  final ParkingSpot spot;
  final bool selected;
  final Color statusColor;
  final String statusLabel;
  final VoidCallback onTap, onBook;
  const _SpotCard({required this.spot, required this.selected, required this.statusColor, required this.statusLabel, required this.onTap, required this.onBook});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? AppTheme.accentDark : AppTheme.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkBg.withOpacity(selected ? 0.05 : 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: AppTheme.parkingBg, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.directions_car_filled_rounded, color: AppTheme.parkingFg, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(spot.name, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.location_on_rounded, size: 12, color: AppTheme.text3),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  spot.address, 
                  style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(spot.pricePerHour, style: AppType.figures(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(statusLabel, style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
            ),
          ]),
        ]),
        const SizedBox(height: 14),
        const Divider(),
        const SizedBox(height: 12),
        Row(children: [
          _Tag(icon: Icons.directions_walk_rounded, label: spot.distance),
          const SizedBox(width: 12),
          _Tag(icon: spot.type == SpotType.covered ? Icons.garage_rounded : Icons.wb_sunny_rounded,
              label: spot.type == SpotType.covered ? 'Covered' : 'Open'),
          const SizedBox(width: 12),
          _Tag(icon: Icons.event_seat_rounded, label: '${spot.available}/${spot.total} free'),
          const Spacer(),
          if (spot.available > 0)
            GestureDetector(
              onTap: onBook,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.accent, 
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(color: AppTheme.accent.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3)),
                  ]
                ),
                child: Text('Book', style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.text1)),
              ),
            ),
        ]),
      ]),
    ),
  );
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Tag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 14, color: AppTheme.text3),
    const SizedBox(width: 4),
    Text(label, style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w500)),
  ]);
}

// ── Booking Sheet ──
class _BookingSheet extends StatefulWidget {
  final ParkingSpot spot;
  const _BookingSheet({required this.spot});
  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  bool _confirming = false;

  Future<void> _confirm() async {
    if (_confirming) return;
    setState(() => _confirming = true);

    final booking = context.read<AppState>().createBooking(widget.spot);
    if (!mounted) return;

    // Capture the navigator BEFORE popping so the context stays valid
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(builder: (_) => NavigationScreen(booking: booking)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 24, left: 24, right: 24, top: 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.spot.name, style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text1)),
            const SizedBox(height: 3),
            Text(widget.spot.address, style: AppType.sans(fontSize: 13, color: AppTheme.text2, fontWeight: FontWeight.w500)),
          ])),
          Text(widget.spot.pricePerHour, style: AppType.figures(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.accentDark)),
        ]),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),

        // Arrival window notice — replaces the old hourly-duration picker.
        // Billing is based on actual time parked, not a pre-selected duration.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.accent.withOpacity(0.25), width: 1.5),
          ),
          child: Row(children: [
            const Icon(Icons.timer_outlined, color: AppTheme.accentDark, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'No need to pick a duration — you have 30 minutes to reach the lot after confirming, and you\'re billed for the time you actually park.',
                style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.text1, height: 1.4),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),

        Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Rate', style: AppType.sans(fontSize: 11, color: AppTheme.text2, fontWeight: FontWeight.w500)),
            Text(widget.spot.pricePerHour, style: AppType.figures(fontSize: 24, fontWeight: FontWeight.w700, color: AppTheme.text1)),
          ]),
          const Spacer(),
          SizedBox(
            width: 170, height: 50,
            child: ElevatedButton(
              onPressed: _confirming ? null : _confirm,
              child: _confirming
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('Confirm Booking', style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ]),
    );
  }
}


class _PinTailPainter extends CustomPainter {
  final Color color;
  const _PinTailPainter({this.color = AppTheme.darkBg});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
