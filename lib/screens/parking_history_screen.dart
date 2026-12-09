import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ParkingHistoryScreen extends StatefulWidget {
  const ParkingHistoryScreen({super.key});
  @override
  State<ParkingHistoryScreen> createState() => _ParkingHistoryScreenState();
}

class _ParkingHistoryScreenState extends State<ParkingHistoryScreen> {
  String _filter = 'All';
  int? _expanded;

  static const _sessions = [
    _Session(id: 'BK0012', spot: 'Valluvar Kottam Parking', location: 'Nungambakkam, Chennai', date: 'Today', entry: '09:15 AM', exit: '11:45 AM', duration: '2h 30m', amount: 50),
    _Session(id: 'BK0011', spot: 'Khader Nawaz Khan Rd', location: 'Khadar Nawaz Khan Rd, Nungambakkam', date: 'Yesterday', entry: '02:00 PM', exit: '05:30 PM', duration: '3h 30m', amount: 105),
    _Session(id: 'BK0010', spot: 'Taj Coromandel Parking', location: 'Nungambakkam High Rd, Chennai', date: '20 Jun', entry: '10:00 AM', exit: '12:00 PM', duration: '2h 00m', amount: 30),
    _Session(id: 'BK0009', spot: 'Sterling Road Junction', location: 'Sterling Rd, Nungambakkam', date: '18 Jun', entry: '04:00 PM', exit: '06:15 PM', duration: '2h 15m', amount: 56),
    _Session(id: 'BK0008', spot: 'Ispahani Centre Basement', location: 'Nungambakkam High Rd, Chennai', date: '15 Jun', entry: '08:30 AM', exit: '06:30 PM', duration: '10h 00m', amount: 400),
  ];

  static const _stats = [
    _Stat(label: 'Total Trips', value: '28', icon: Icons.repeat_rounded, color: AppTheme.historyFg, bg: AppTheme.historyBg),
    _Stat(label: 'Total Spent', value: '₹1,240', icon: Icons.account_balance_wallet_outlined, color: AppTheme.green, bg: AppTheme.bookBg),
    _Stat(label: 'Hours Parked', value: '84h', icon: Icons.schedule_rounded, color: AppTheme.accentDark, bg: AppTheme.parkingBg),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(children: [
        // Header
        Container(
          color: AppTheme.historyFg,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16, right: 16, bottom: 18,
          ),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 38, height: 38,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Parking History', 
                style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.15),
              ),
            ),
            const Icon(Icons.filter_list_rounded, color: Colors.white, size: 22),
          ]),
        ),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            physics: const BouncingScrollPhysics(),
            children: [
              // Stats row
              Row(
                children: _stats.map((s) => Expanded(child: Padding(
                  padding: EdgeInsets.only(right: s != _stats.last ? 10 : 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: s.bg, 
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: s.color.withOpacity(0.08)),
                    ),
                    child: Column(children: [
                      Icon(s.icon, color: s.color, size: 20),
                      const SizedBox(height: 8),
                      Text(s.value, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: s.color)),
                      const SizedBox(height: 2),
                      Text(s.label, textAlign: TextAlign.center, style: AppType.sans(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.text2, height: 1.2)),
                    ]),
                  ),
                ))).toList(),
              ),
              const SizedBox(height: 20),

              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: ['All', 'This Week', 'This Month', 'Last Month'].map((f) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _filter = f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: _filter == f ? AppTheme.historyFg : AppTheme.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _filter == f ? AppTheme.historyFg : AppTheme.border, width: 1.5),
                        ),
                        child: Text(
                          f, 
                          style: AppType.sans(
                            fontSize: 12, 
                            fontWeight: FontWeight.w700, 
                            color: _filter == f ? Colors.white : AppTheme.text2,
                          ),
                        ),
                      ),
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 20),

              Text('${_sessions.length} Sessions', style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.text2)),
              const SizedBox(height: 12),

              // Sessions
              ..._sessions.asMap().entries.map((e) {
                final i = e.key;
                final s = e.value;
                final open = _expanded == i;
                return GestureDetector(
                  onTap: () => setState(() => _expanded = open ? null : i),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Timeline accent bar
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 4,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: open ? AppTheme.historyFg : AppTheme.border,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          // Card content
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.card,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: open ? AppTheme.historyFg.withOpacity(0.3) : AppTheme.border,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.darkBg.withOpacity(open ? 0.04 : 0.02),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Column(children: [
                                Row(children: [
                                  Container(
                                    width: 40, height: 40,
                                    decoration: BoxDecoration(
                                      color: open ? AppTheme.historyBg : AppTheme.bg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(Icons.location_on_rounded,
                                        color: open ? AppTheme.historyFg : AppTheme.text3, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(s.spot, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1)),
                                    const SizedBox(height: 2),
                                    Text(s.location, style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w500)),
                                  ])),
                                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                    Text('₹${s.amount}', style: AppType.figures(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1)),
                                    const SizedBox(height: 2),
                                    Text(s.date, style: AppType.sans(fontSize: 11, color: AppTheme.text3, fontWeight: FontWeight.w500)),
                                  ]),
                                ]),
                                const SizedBox(height: 12),
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(8)),
                                    child: Row(children: [
                                      const Icon(Icons.schedule_rounded, size: 12, color: AppTheme.text3),
                                      const SizedBox(width: 4),
                                      Text('${s.entry} – ${s.exit}', style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w600)),
                                    ]),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: AppTheme.historyBg, borderRadius: BorderRadius.circular(8)),
                                    child: Text(s.duration, style: AppType.sans(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.historyFg)),
                                  ),
                                  const Spacer(),
                                  Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                      color: AppTheme.text3, size: 20),
                                ]),

                                if (open) ...[
                                  const SizedBox(height: 14),
                                  const Divider(height: 1),
                                  const SizedBox(height: 14),
                                  _DetailRow(label: 'Booking ID', value: s.id),
                                  _DetailRow(label: 'Status', value: 'Completed', valueColor: AppTheme.green),
                                  const SizedBox(height: 14),
                                  GestureDetector(
                                    onTap: () {},
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.historyBg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: AppTheme.historyFg.withOpacity(0.08)),
                                      ),
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        const Icon(Icons.receipt_long_rounded, size: 16, color: AppTheme.historyFg),
                                        const SizedBox(width: 8),
                                        Text('Download Receipt', style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.historyFg)),
                                      ]),
                                    ),
                                  ),
                                ],
                              ]),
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
        ),
      ]),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  final Color? valueColor;
  const _DetailRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Text(label, style: AppType.sans(fontSize: 13, color: AppTheme.text2, fontWeight: FontWeight.w500)),
      const Spacer(),
      Text(value, style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor ?? AppTheme.text1)),
    ]),
  );
}

class _Session {
  final String id, spot, location, date, entry, exit, duration;
  final int amount;
  const _Session({required this.id, required this.spot, required this.location, required this.date, required this.entry, required this.exit, required this.duration, required this.amount});
}

class _Stat {
  final String label, value;
  final IconData icon;
  final Color color, bg;
  const _Stat({required this.label, required this.value, required this.icon, required this.color, required this.bg});
}
