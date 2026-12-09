import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  double _balance = 480.00;
  final TextEditingController _amountController = TextEditingController();

  final List<Map<String, dynamic>> _transactions = [
    {
      'title': 'Parking Slot Assigned - City Square',
      'date': 'Today, 02:30 PM',
      'amount': -60.00,
      'isRefund': false,
    },
    {
      'title': 'Wallet Recharge - UPI',
      'date': 'Yesterday, 11:00 AM',
      'amount': 500.00,
      'isRefund': true,
    },
    {
      'title': 'Parking Slot Assigned - Tech Park',
      'date': '10 July, 09:15 AM',
      'amount': -120.00,
      'isRefund': false,
    },
    {
      'title': 'Refund - Cancelled Booking',
      'date': '08 July, 05:00 PM',
      'amount': 40.00,
      'isRefund': true,
    },
  ];

  void _recharge(double amount) {
    if (amount <= 0) return;
    setState(() {
      _balance += amount;
      _transactions.insert(0, {
        'title': 'Wallet Recharge',
        'date': 'Just Now',
        'amount': amount,
        'isRefund': true,
      });
    });
    _amountController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Successfully recharged ₹${amount.toStringAsFixed(0)}!'),
        backgroundColor: AppTheme.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.text1),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Wallet & Payments',
          style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Balance Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.accentDark, AppTheme.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentDark.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Balance',
                    style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.8)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${_balance.toStringAsFixed(2)}',
                    style: AppType.figures(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.2),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.security_rounded, color: Colors.white70, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '100% Secured Payments',
                        style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Quick Recharge
            Text(
              'Quick Recharge',
              style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration(radius: 20),
              child: Column(
                children: [
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.text1),
                    decoration: InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: AppType.sans(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.text1),
                      hintText: 'Enter amount',
                      hintStyle: AppType.sans(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.text2),
                      filled: true,
                      fillColor: AppTheme.bg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [100.0, 200.0, 500.0].map((amount) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            onTap: () => _recharge(amount),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppTheme.border, width: 1.5),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  '+₹${amount.toStringAsFixed(0)}',
                                  style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text1),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        final val = double.tryParse(_amountController.text) ?? 0.0;
                        if (val > 0) {
                          _recharge(val);
                        }
                      },
                      child: Text(
                        'Recharge Wallet',
                        style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Transactions History
            Text(
              'Recent Transactions',
              style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _transactions.length,
              itemBuilder: (context, index) {
                final tx = _transactions[index];
                final isRefund = tx['isRefund'] as bool;
                final amount = tx['amount'] as double;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(radius: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isRefund ? AppTheme.bookBg : AppTheme.challanBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isRefund ? Icons.add_rounded : Icons.remove_rounded,
                          color: isRefund ? AppTheme.green : AppTheme.challanFg,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx['title'] as String,
                              style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text1),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tx['date'] as String,
                              style: AppType.sans(fontSize: 11, fontWeight: FontWeight.w500, color: AppTheme.text2),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${isRefund ? "+" : "-"}₹${amount.abs().toStringAsFixed(0)}',
                        style: AppType.sans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isRefund ? AppTheme.green : AppTheme.text1,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
