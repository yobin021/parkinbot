import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'find_parking_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // Map indices to screens: 0 = Home (Dashboard), 1 = Parking (FindParking), 2 = Profile
    final idx = state.navIndex;
    final displayIndex = idx > 2 ? 0 : idx; // Fallback to 0 if out of bounds

    final screens = [
      const DashboardScreen(),
      const FindParkingScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          IndexedStack(index: displayIndex, children: screens),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomNav(
              currentIndex: displayIndex,
              onTap: (newIndex) {
                state.setNavIndex(newIndex);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  State<_BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<_BottomNav> with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _scanAnim;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.15).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
      TweenSequenceItem(tween: Tween<double>(begin: 1.15, end: 1.0).chain(CurveTween(curve: Curves.bounceOut)), weight: 70),
    ]).animate(_animCtrl);
    
    _scanAnim = Tween<double>(begin: -0.1, end: 1.1).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut),
    );

    _animCtrl.addStatusListener((status) {
      if (status == AnimationStatus.forward) {
        setState(() => _isScanning = true);
      } else if (status == AnimationStatus.completed) {
        setState(() => _isScanning = false);
      }
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    _animCtrl.forward(from: 0.0);
    widget.onTap(1);
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = const Color(0xFF00D2FF); // Premium bright neon blue
    final inactiveColor = Colors.white.withOpacity(0.65);

    return Container(
      height: 120, // Height to accommodate the floating center button
      color: Colors.transparent,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Custom Shaped Background using ClipPath
          ClipPath(
            clipper: _BottomNavClipper(),
            child: Container(
              height: 80,
              width: double.infinity,
              color: const Color(0xFF1E293B), // Sleek dark color
            ),
          ),

          // Navigation Items Row
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 80,
            child: Row(
              children: [
                // Left Tab: Home
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => widget.onTap(0),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.currentIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
                            size: 26,
                            color: widget.currentIndex == 0 ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Home',
                            style: AppType.sans(
                              fontSize: 12,
                              fontWeight: widget.currentIndex == 0 ? FontWeight.w700 : FontWeight.w600,
                              color: widget.currentIndex == 0 ? activeColor : inactiveColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Center spacing for the protruding button
                const SizedBox(width: 80),

                // Right Tab: Profile
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => widget.onTap(2),
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.currentIndex == 2 ? Icons.person_rounded : Icons.person_outline_rounded,
                            size: 26,
                            color: widget.currentIndex == 2 ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Profile',
                            style: AppType.sans(
                              fontSize: 12,
                              fontWeight: widget.currentIndex == 2 ? FontWeight.w700 : FontWeight.w600,
                              color: widget.currentIndex == 2 ? activeColor : inactiveColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Central Protruding Button
          Positioned(
            top: 10,
            child: GestureDetector(
              onTap: _handleTap,
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E293B), // Dark outer ring base
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black38,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Stack(
                    children: [
                      // Inner Logo Container
                      Container(
                        decoration: BoxDecoration(
                          color: activeColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: activeColor.withOpacity(0.35),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(100),
                          child: Image.asset(
                            'assets/logo.jpg',
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      
                      // Scanner Overlay Effect
                      if (_isScanning)
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _scanAnim,
                            builder: (context, child) {
                              final topOffset = _scanAnim.value * 56.0; // container size is 56 inside padding
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(100),
                                child: Stack(
                                  children: [
                                    // Scan Line
                                    Positioned(
                                      top: topOffset,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        height: 3,
                                        decoration: BoxDecoration(
                                          color: activeColor,
                                          boxShadow: [
                                            BoxShadow(
                                              color: activeColor.withOpacity(0.8),
                                              blurRadius: 6,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Scanning vertical gradient glow trail
                                    Positioned(
                                      top: topOffset - 20,
                                      left: 0,
                                      right: 0,
                                      height: 20,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.transparent,
                                              activeColor.withOpacity(0.15),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Clipper to create the dip/notch in the center of the navbar
class _BottomNavClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    const radius = 24.0; // Corner radius of the navbar

    path.moveTo(0, radius);
    
    // Top-left rounded corner
    path.quadraticBezierTo(0, 0, radius, 0);

    // Straight line to the center dip start
    final dipWidth = 90.0;
    final dipStart = (size.width - dipWidth) / 2;
    path.lineTo(dipStart, 0);

    // Curved dip/notch to house the circular button
    final controlPoint1 = Offset(dipStart + 15, 0);
    final controlPoint2 = Offset(dipStart + 15, 34);
    final endPoint1 = Offset(size.width / 2, 34);
    
    path.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, endPoint1.dx, endPoint1.dy);

    final controlPoint3 = Offset(size.width - (dipStart + 15), 34);
    final controlPoint4 = Offset(size.width - (dipStart + 15), 0);
    final endPoint2 = Offset(size.width - dipStart, 0);

    path.cubicTo(controlPoint3.dx, controlPoint3.dy, controlPoint4.dx, controlPoint4.dy, endPoint2.dx, endPoint2.dy);

    // Straight line to the top-right corner
    path.lineTo(size.width - radius, 0);

    // Top-right rounded corner
    path.quadraticBezierTo(size.width, 0, size.width, radius);

    // Right edge and bottom
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
