import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'find_parking_screen.dart';
import 'parking_history_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'wallet_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final PageController _carouselCtrl = PageController();
  int _carouselIndex = 0;
  Timer? _carouselTimer;

  @override
  void initState() {
    super.initState();
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_carouselCtrl.hasClients) {
        final next = (_carouselIndex + 1) % 3;
        _carouselCtrl.animateToPage(
          next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _carouselCtrl.dispose();
    super.dispose();
  }

  void _goto(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Premium App Bar & Greeting Header ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    // Location selection & Logo representation
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.near_me_rounded, color: AppTheme.accentDark, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                'Nungambakkam, Chennai',
                                style: AppType.sans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.text1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.text2, size: 16),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$greeting, ${user?.name.split(' ').first ?? 'Jose'} 👋',
                            style: AppType.sans(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.text1,
                              letterSpacing: -0.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Notification Button
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.border, width: 1.5),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(Icons.notifications_none_rounded, color: AppTheme.text1, size: 20),
                            Positioned(
                              top: 11,
                              right: 12,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppTheme.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Profile Avatar
                    GestureDetector(
                      onTap: () => _goto(const ProfileScreen()),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.accentLight, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accentDark.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            (user?.name.isNotEmpty == true) ? user!.name[0].toUpperCase() : 'J',
                            style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text1),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Large Smart Search Bar ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: InkWell(
                  onTap: () => _goto(const FindParkingScreen()),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: AppTheme.cardDecoration(radius: 20),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: AppTheme.accentDark, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Search Parking Locations',
                                style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text1),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Find spots near your current location',
                                style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w500, color: AppTheme.text2),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 28,
                          width: 1,
                          color: AppTheme.border,
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.mic_none_rounded, color: AppTheme.text2, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Hero Auto-Scroll Carousel ──
            SliverToBoxAdapter(
              child: Column(
                children: [
                  SizedBox(
                    height: 140,
                    child: PageView(
                      controller: _carouselCtrl,
                      onPageChanged: (i) => setState(() => _carouselIndex = i),
                      children: [
                        _buildCarouselCard(
                          title: 'GET 30% DISCOUNT',
                          desc: 'Save on your first parking reservation',
                          code: 'PARK30',
                          color1: const Color(0xFF0F1720),
                          color2: const Color(0xFF1E293B),
                          accentColor: AppTheme.accent,
                        ),
                        _buildCarouselCard(
                          title: 'SECURE YOUR SPOT',
                          desc: 'Reserve premium parking spots in advance',
                          code: 'BOOK NOW',
                          color1: const Color(0xFF0EA5E9),
                          color2: const Color(0xFF0369A1),
                          accentColor: Colors.white,
                        ),
                        _buildCarouselCard(
                          title: 'BOOKING HISTORY',
                          desc: 'Track your parking usage and receipts easily',
                          code: 'VIEW NOW',
                          color1: const Color(0xFFD97706),
                          color2: const Color(0xFFB45309),
                          accentColor: Colors.white,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Animated Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) {
                      final active = i == _carouselIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? AppTheme.accentDark : AppTheme.border,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),



            // ── Services Section ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Text(
                  'All Services',
                  style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.95,
                  children: [
                    _buildServiceItem(
                      icon: Icons.directions_car_filled_rounded,
                      label: 'Parking',
                      gradient: const [AppTheme.accentLight, AppTheme.accentDark],
                      onTap: () => _goto(const FindParkingScreen()),
                    ),
                    _buildServiceItem(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Wallet',
                      gradient: const [Color(0xFF34D6E4), Color(0xFF0EA5E9)],
                      onTap: () => _goto(const WalletScreen()),
                    ),
                    _buildServiceItem(
                      icon: Icons.receipt_long_rounded,
                      label: 'History',
                      gradient: const [Color(0xFFFFC864), Color(0xFFD97706)],
                      onTap: () => _goto(const ParkingHistoryScreen()),
                    ),
                  ],
                ),
              ),
            ),

            // ── Wallet ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: InkWell(
                  onTap: () => _goto(const WalletScreen()),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.cardDecoration(),
                    child: Row(
                      children: [
                        _buildElevatedIconBadge(
                          icon: Icons.account_balance_wallet_rounded,
                          gradient: const [Color(0xFF34D6E4), Color(0xFF0EA5E9)],
                          size: 48,
                          iconSize: 22,
                          radius: 15,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Wallet Balance',
                                style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.text2),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₹480.00',
                                style: AppType.sans(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.text1),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Recharge',
                            style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.text1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),



            // ── Recent Activity / Bookings ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  children: [
                    Text(
                      'Recent Activity',
                      style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _goto(const ParkingHistoryScreen()),
                      child: Text(
                        'See all',
                        style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.accentDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = _recentItems[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _buildRecentItemCard(item),
                  );
                },
                childCount: _recentItems.length,
              ),
            ),



            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }

  Widget _buildCarouselCard({
    required String title,
    required String desc,
    required String code,
    required Color color1,
    required Color color2,
    required Color accentColor,
  }) =>
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color1, color2], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -30,
              bottom: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accentColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                title,
                                style: AppType.sans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: accentColor,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              desc,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.sans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -0.15,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              'Use Code: ',
                              style: AppType.sans(fontSize: 11, color: Colors.white.withOpacity(0.6)),
                            ),
                            Text(
                              code,
                              style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.local_offer_rounded, color: accentColor, size: 44),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildElevatedIconBadge({
    required IconData icon,
    required List<Color> gradient,
    double size = 58,
    double iconSize = 24,
    double radius = 18,
  }) =>
      Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: gradient.last.withOpacity(0.38),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: gradient.first.withOpacity(0.18),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Glossy highlight for a premium, elevated feel
            Positioned(
              top: -size * 0.35,
              left: -size * 0.15,
              child: Container(
                width: size * 0.95,
                height: size * 0.95,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.16),
                ),
              ),
            ),
            Positioned(
              right: -size * 0.25,
              bottom: -size * 0.3,
              child: Container(
                width: size * 0.6,
                height: size * 0.6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.06),
                ),
              ),
            ),
            Icon(icon, color: Colors.white, size: iconSize),
          ],
        ),
      );

  Widget _buildServiceItem({
    required IconData icon,
    required String label,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildElevatedIconBadge(icon: icon, gradient: gradient, size: 58, iconSize: 24, radius: 18),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: AppType.sans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.text1,
                letterSpacing: -0.05,
              ),
            ),
          ],
        ),
      );

  Widget _buildRecentItemCard(Map<String, String> item) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.cardDecoration(radius: 18),
        child: Row(
          children: [
            _buildElevatedIconBadge(
              icon: Icons.directions_car_filled_rounded,
              gradient: const [AppTheme.accentLight, AppTheme.accentDark],
              size: 44,
              iconSize: 20,
              radius: 14,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['name']!,
                    style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.text1),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['sub']!,
                    style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.text2),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item['amount']!,
                  style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.text1),
                ),
                const SizedBox(height: 2),
                Text(
                  item['date']!,
                  style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w500, color: AppTheme.text3),
                ),
              ],
            ),
          ],
        ),
      );
}

const List<Map<String, String>> _recentItems = [
  {'type': 'parking', 'name': 'City Square Parking', 'sub': 'Slot A-12 · 2h 30m', 'amount': '₹50', 'date': 'Today'},
  {'type': 'parking', 'name': 'Park Avenue Basement', 'sub': 'Slot C-05 · 3h 00m', 'amount': '₹90', 'date': '20 Jun'},
];
