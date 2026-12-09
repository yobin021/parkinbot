import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final List<_NotifItem> _items = [
    _NotifItem(
      id: '1',
      title: 'Booking Confirmed',
      body: 'Your spot at City Square Parking is reserved. Space A-12 is waiting for you.',
      time: '10 mins ago',
      icon: Icons.directions_car_filled_rounded,
      color: AppTheme.parkingFg,
      bg: AppTheme.parkingBg,
      unread: true,
    ),
    _NotifItem(
      id: '2',
      title: 'Payment Successful',
      body: 'Receipt generated. ₹120.00 successfully paid for your parking session at Basement B.',
      time: 'Yesterday',
      icon: Icons.check_circle_outline_rounded,
      color: AppTheme.parkingFg,
      bg: AppTheme.parkingBg,
      unread: false,
    ),
    _NotifItem(
      id: '3',
      title: 'Session Completed',
      body: 'Your parking session at Forum Mall has completed. Thank you for parking with us!',
      time: '2 days ago',
      icon: Icons.history_rounded,
      color: AppTheme.parkingFg,
      bg: AppTheme.parkingBg,
      unread: false,
    ),
  ];

  void _markAllRead() {
    setState(() {
      for (var item in _items) {
        item.unread = false;
      }
    });
  }

  void _deleteNotif(String id) {
    setState(() {
      _items.removeWhere((item) => item.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        children: [
          // Header
          Container(
            color: AppTheme.card,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 12,
              left: 16, right: 16, bottom: 16,
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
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
                Text(
                  'Notifications',
                  style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15),
                ),
                const Spacer(),
                if (_items.any((item) => item.unread))
                  GestureDetector(
                    onTap: _markAllRead,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Mark all read',
                        style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.accentDark),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Notification List
          Expanded(
            child: _items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 64, height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Icon(Icons.notifications_none_rounded, size: 28, color: AppTheme.text3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'All caught up!',
                          style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No new notifications for you right now.',
                          style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.text2),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (ctx, i) {
                      final item = _items[i];
                      return Dismissible(
                        key: Key(item.id),
                        onDismissed: (_) => _deleteNotif(item.id),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: AppTheme.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.delete_outline_rounded, color: AppTheme.red, size: 22),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: item.unread ? AppTheme.card : AppTheme.card.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: item.unread ? AppTheme.border : AppTheme.border.withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(
                                  color: item.bg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(item.icon, color: item.color, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: AppType.sans(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: item.unread ? AppTheme.text1 : AppTheme.text2,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          item.time,
                                          style: AppType.sans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.text3,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      item.body,
                                      style: AppType.sans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: item.unread ? AppTheme.text2 : AppTheme.text3,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotifItem {
  final String id;
  final String title;
  final String body;
  final String time;
  final IconData icon;
  final Color color;
  final Color bg;
  bool unread;

  _NotifItem({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.icon,
    required this.color,
    required this.bg,
    required this.unread,
  });
}
