import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'parking_history_screen.dart';
import 'wallet_screen.dart';
import 'auth_screen.dart';
import 'settings_screen.dart';
import 'my_bookings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log Out?', style: AppType.sans(fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15)),
        content: Text(
          'Are you sure you want to log out of your account?',
          style: AppType.sans(color: AppTheme.text2, fontSize: 14, fontWeight: FontWeight.w500),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text('Cancel', style: AppType.sans(color: AppTheme.text2, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text('Log Out', style: AppType.sans(color: AppTheme.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    context.read<AppState>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;

    final menuSections = [
      _Section(title: 'Parking', items: [
        _MenuItem(icon: Icons.bookmark_border_rounded, label: 'My Bookings', screen: const MyBookingsScreen()),
        _MenuItem(icon: Icons.history_rounded, label: 'Parking History', screen: const ParkingHistoryScreen()),
      ]),
      _Section(title: 'Account & Settings', items: [
        _MenuItem(icon: Icons.account_balance_wallet_outlined, label: 'Wallet & Payments', screen: const WalletScreen()),
        _MenuItem(icon: Icons.settings_rounded, label: 'Settings', screen: const SettingsScreen()),
      ]),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            backgroundColor: AppTheme.card,
            elevation: 0, pinned: true, floating: true, expandedHeight: 0,
            automaticallyImplyLeading: false,
            titleSpacing: 20,
            title: Text('Profile', style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15)),
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile card
                Container(
                  color: AppTheme.card,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Row(children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        color: AppTheme.accent, shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.accentLight, width: 3),
                      ),
                      child: Center(child: Text(
                        (user?.name.isNotEmpty == true) ? user!.name[0].toUpperCase() : 'U',
                        style: AppType.sans(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.text1),
                      )),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(user?.name ?? 'User', style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text1)),
                      const SizedBox(height: 4),
                      Text('+91 ${user?.phone ?? ''}', style: AppType.sans(fontSize: 14, color: AppTheme.text2, fontWeight: FontWeight.w500)),
                    ])),
                    const Icon(Icons.chevron_right_rounded, color: AppTheme.text3),
                  ]),
                ),

                const SizedBox(height: 12),

                // Menu sections
                ...menuSections.map((sec) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                      child: Text(sec.title, style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text2)),
                    ),
                    Container(
                      color: AppTheme.card,
                      child: Column(
                        children: List.generate(sec.items.length, (i) {
                          final item = sec.items[i];
                          return Column(
                            children: [
                              InkWell(
                                onTap: item.screen != null
                                    ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => item.screen!))
                                    : () {},
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                  child: Row(children: [
                                    Container(
                                      width: 36, height: 36,
                                      decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(10)),
                                      child: Icon(item.icon, size: 19, color: AppTheme.text2),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(item.label, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.text1)),
                                    ])),
                                    const Icon(Icons.chevron_right_rounded, color: AppTheme.text3, size: 20),
                                  ]),
                                ),
                              ),
                              if (i < sec.items.length - 1)
                                const Divider(indent: 70),
                            ],
                          );
                        }),
                      ),
                    ),
                  ],
                )),

                // Logout
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => _confirmLogout(context),
                  child: Container(
                    color: AppTheme.card,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(color: AppTheme.red.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.logout_rounded, size: 19, color: AppTheme.red),
                      ),
                      const SizedBox(width: 14),
                      Text('Log Out', style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.red)),
                    ]),
                  ),
                ),
                const SizedBox(height: 110),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section { final String title; final List<_MenuItem> items; const _Section({required this.title, required this.items}); }
class _MenuItem { final IconData icon; final String label; final Widget? screen; const _MenuItem({required this.icon, required this.label, this.screen}); }
