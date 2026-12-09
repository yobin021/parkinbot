import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'auth_screen.dart';
import '../barrier/screens/bot_scan_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  PackageInfo? _packageInfo;
  bool _clearingCache = false;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _packageInfo = info);
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: AppType.sans(fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.darkBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Language ──
  Future<void> _showLanguageSheet() async {
    final appState = context.read<AppState>();
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _PickerSheet(
        title: 'Choose Language',
        options: AppState.supportedLanguages,
        current: appState.language,
      ),
    );
    if (selected != null && selected != appState.language) {
      appState.setLanguage(selected);
      _toast('Language set to $selected');
    }
  }

  // ── Distance unit ──
  Future<void> _showUnitSheet() async {
    final appState = context.read<AppState>();
    final options = {'Kilometers (km)': true, 'Miles (mi)': false};
    final selected = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _PickerSheet(
        title: 'Distance Unit',
        options: options.keys.toList(),
        current: appState.useKmUnit ? 'Kilometers (km)' : 'Miles (mi)',
        onSelect: (label) => Navigator.pop(context, options[label]),
      ),
    );
    if (selected != null && selected != appState.useKmUnit) {
      appState.setUseKmUnit(selected);
      _toast(selected ? 'Distances now shown in kilometers' : 'Distances now shown in miles');
    }
  }

  // ── Clear cache ──
  Future<void> _confirmClearCache() async {
    final confirmed = await _confirmDialog(
      title: 'Clear Cache?',
      message: 'This clears temporary data such as cached map tiles and images. Your profile and bookings are not affected.',
      confirmLabel: 'Clear',
      confirmColor: AppTheme.accentDark,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _clearingCache = true);
    final freedMb = await context.read<AppState>().clearCache();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    if (!mounted) return;
    setState(() => _clearingCache = false);
    _toast('Cache cleared • ${freedMb.toStringAsFixed(1)} MB freed');
  }

  // ── Help Center ──
  void _showHelpCenter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _HelpCenterSheet(),
    );
  }

  // ── About ──
  void _showAbout() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            width: 40, height: 40,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(12)),
            child: Image.asset('assets/logo.jpg', fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Text('ParkinToday', style: AppType.sans(fontWeight: FontWeight.w700, color: AppTheme.text1)),
        ]),
        content: Text(
          'Version ${_packageInfo?.version ?? '1.0.0'} (build ${_packageInfo?.buildNumber ?? '1'})\n\n'
          'Smart parking, made simple. Find, book and pay for parking in seconds.',
          style: AppType.sans(color: AppTheme.text2, fontSize: 14, fontWeight: FontWeight.w500, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('Close', style: AppType.sans(color: AppTheme.accentDark, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── Rate app ──
  void _showRateDialog() {
    int rating = 5;
    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setLocal) => AlertDialog(
          backgroundColor: AppTheme.card,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Rate ParkinToday', style: AppType.sans(fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Enjoying the app? Let us know!', style: AppType.sans(color: AppTheme.text2, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final filled = i < rating;
                  return IconButton(
                    onPressed: () => setLocal(() => rating = i + 1),
                    icon: Icon(
                      filled ? Icons.star_rounded : Icons.star_border_rounded,
                      color: AppTheme.amber,
                      size: 30,
                    ),
                  );
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text('Not now', style: AppType.sans(color: AppTheme.text2, fontWeight: FontWeight.w600)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                _toast('Thanks for rating us $rating ★!');
              },
              child: Text('Submit', style: AppType.sans(color: AppTheme.accentDark, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Logout ──
  Future<void> _confirmLogout() async {
    final confirmed = await _confirmDialog(
      title: 'Log Out?',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Log Out',
      confirmColor: AppTheme.red,
    );
    if (confirmed != true || !mounted) return;

    context.read<AppState>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  // ── Delete account ──
  Future<void> _confirmDeleteAccount() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setLocal) {
          final canDelete = controller.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            backgroundColor: AppTheme.card,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Delete Account', style: AppType.sans(fontWeight: FontWeight.w700, color: AppTheme.red, letterSpacing: -0.15)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This permanently deletes your profile and saved preferences. This cannot be undone.',
                  style: AppType.sans(color: AppTheme.text2, fontSize: 13, fontWeight: FontWeight.w500, height: 1.4),
                ),
                const SizedBox(height: 14),
                Text('Type DELETE to confirm', style: AppType.sans(color: AppTheme.text3, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                TextField(
                  controller: controller,
                  onChanged: (_) => setLocal(() {}),
                  textCapitalization: TextCapitalization.characters,
                  style: AppType.sans(fontWeight: FontWeight.w600, color: AppTheme.text1),
                  decoration: const InputDecoration(hintText: 'DELETE', isDense: true),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx, false),
                child: Text('Cancel', style: AppType.sans(color: AppTheme.text2, fontWeight: FontWeight.w600)),
              ),
              TextButton(
                onPressed: canDelete ? () => Navigator.pop(dialogCtx, true) : null,
                child: Text(
                  'Delete Forever',
                  style: AppType.sans(color: canDelete ? AppTheme.red : AppTheme.text3, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true || !mounted) return;

    await context.read<AppState>().deleteAccount();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  Future<bool?> _confirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: AppType.sans(fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15)),
        content: Text(message, style: AppType.sans(color: AppTheme.text2, fontSize: 14, fontWeight: FontWeight.w500)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text('Cancel', style: AppType.sans(color: AppTheme.text2, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(confirmLabel, style: AppType.sans(color: confirmColor, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppTheme.text1),
        title: Text(
          'Settings',
          style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        children: [
          _SectionTitle('Preferences'),
          _SettingsTile(
            icon: Icons.notifications_active_rounded,
            title: 'Push Notifications',
            subtitle: appState.notificationsEnabled ? 'Booking alerts, reminders & offers on' : 'Notifications are muted',
            trailing: Switch(
              value: appState.notificationsEnabled,
              activeTrackColor: AppTheme.accent,
              onChanged: (val) {
                context.read<AppState>().toggleNotifications(val);
                _toast(val ? 'Push notifications enabled' : 'Push notifications disabled');
              },
            ),
          ),
          _SettingsTile(
            icon: Icons.dark_mode_rounded,
            title: 'Dark Theme',
            subtitle: appState.isDarkMode ? 'Dark theme is on' : 'Light theme is on',
            trailing: Switch(
              value: appState.isDarkMode,
              activeTrackColor: AppTheme.accent,
              onChanged: (val) {
                context.read<AppState>().toggleDarkMode(val);
                _toast(val ? 'Dark theme enabled' : 'Dark theme disabled');
              },
            ),
          ),
          _SettingsTile(
            icon: Icons.straighten_rounded,
            title: 'Distance Unit',
            onTap: _showUnitSheet,
            trailing: _TrailingValue(appState.useKmUnit ? 'Kilometers' : 'Miles'),
          ),
          _SettingsTile(
            icon: Icons.language_rounded,
            title: 'Language',
            onTap: _showLanguageSheet,
            trailing: _TrailingValue(appState.language),
          ),

          const SizedBox(height: 24),
          _SectionTitle('Data & Storage'),
          _SettingsTile(
            icon: Icons.cleaning_services_rounded,
            title: 'Clear Cache',
            subtitle: 'Free up space used by temporary files',
            onTap: _clearingCache ? null : _confirmClearCache,
            trailing: _clearingCache
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentDark))
                : const Icon(Icons.chevron_right_rounded, color: AppTheme.text3),
          ),

          const SizedBox(height: 24),
          _SectionTitle('Barrier Maintenance'),
          _SettingsTile(
            icon: Icons.build_circle_outlined,
            title: 'Admin / maintainer mode',
            subtitle: 'Fleet scan, live diagnostics and logs (admin PIN)',
            onTap: () => Navigator.of(context).push(BotScanScreen.adminRoute()),
          ),

          const SizedBox(height: 24),
          _SectionTitle('Support & Legal'),
          _SettingsTile(
            icon: Icons.help_outline_rounded,
            title: 'Help Center',
            onTap: _showHelpCenter,
          ),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _LegalScreen(
              title: 'Privacy Policy',
              content: _privacyPolicyText,
            ))),
          ),
          _SettingsTile(
            icon: Icons.description_outlined,
            title: 'Terms of Service',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _LegalScreen(
              title: 'Terms of Service',
              content: _termsText,
            ))),
          ),
          _SettingsTile(
            icon: Icons.star_border_rounded,
            title: 'Rate the App',
            onTap: _showRateDialog,
          ),
          _SettingsTile(
            icon: Icons.info_outline_rounded,
            title: 'About',
            trailing: _TrailingValue('v${_packageInfo?.version ?? '1.0.0'}'),
            onTap: _showAbout,
          ),

          const SizedBox(height: 24),
          _SectionTitle('Account'),
          _SettingsTile(
            icon: Icons.logout_rounded,
            title: 'Log Out',
            iconColor: AppTheme.text2,
            onTap: _confirmLogout,
          ),
          _SettingsTile(
            icon: Icons.delete_outline_rounded,
            title: 'Delete Account',
            titleColor: AppTheme.red,
            iconColor: AppTheme.red,
            onTap: _confirmDeleteAccount,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─────────────────────────── Shared small widgets ───────────────────────────

class _TrailingValue extends StatelessWidget {
  final String value;
  const _TrailingValue(this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: AppType.sans(color: AppTheme.text2, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right_rounded, color: AppTheme.text3),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 12, top: 8),
      child: Text(
        title,
        style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text2),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 1.5),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor ?? AppTheme.accentDark, size: 20),
        ),
        title: Text(title, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600, color: titleColor ?? AppTheme.text1)),
        subtitle: subtitle != null
            ? Text(subtitle!, style: AppType.sans(fontSize: 12, color: AppTheme.text3, fontWeight: FontWeight.w500))
            : null,
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: AppTheme.text3),
      ),
    );
  }
}

// ─────────────────────────── Picker sheet ───────────────────────────

class _PickerSheet extends StatelessWidget {
  final String title;
  final List<String> options;
  final String current;
  final void Function(String)? onSelect;

  const _PickerSheet({
    required this.title,
    required this.options,
    required this.current,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          Text(title, style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1)),
          const SizedBox(height: 12),
          ...options.map((opt) {
            final selected = opt == current;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => onSelect != null ? onSelect!(opt) : Navigator.pop(context, opt),
              title: Text(opt, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.text1)),
              trailing: selected ? const Icon(Icons.check_circle_rounded, color: AppTheme.accentDark) : null,
            );
          }),
        ],
      ),
    );
  }
}

// ─────────────────────────── Help Center ───────────────────────────

class _HelpCenterSheet extends StatelessWidget {
  const _HelpCenterSheet();

  static const _faqs = [
    ('How do I book a parking spot?', 'Go to Find Parking, choose a location on the map, select a slot and confirm your booking.'),
    ('How do I cancel a booking?', 'Open My Bookings, select the active booking and tap Cancel. Refunds follow the cancellation policy shown at booking time.'),
    ('How do I add money to my wallet?', 'Go to Wallet & Payments from your Profile tab and tap Add Money to top up using UPI, card or netbanking.'),
    ('I was charged incorrectly, what do I do?', 'Contact support below with your booking ID and our team will review and resolve it within 24-48 hours.'),
  ];

  void _copyAndToast(BuildContext context, String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard', style: AppType.sans(fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.darkBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 18),
              Text('Help Center', style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.1)),
              const SizedBox(height: 4),
              Text('Frequently asked questions', style: AppType.sans(fontSize: 13, color: AppTheme.text2, fontWeight: FontWeight.w500)),
              const SizedBox(height: 16),
              ..._faqs.map((f) => Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(f.$1, style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text1)),
                  iconColor: AppTheme.accentDark,
                  collapsedIconColor: AppTheme.text3,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(f.$2, style: AppType.sans(fontSize: 13, color: AppTheme.text2, fontWeight: FontWeight.w500, height: 1.5)),
                      ),
                    ),
                  ],
                ),
              )),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border, width: 1.5)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Still need help?', style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1)),
                    const SizedBox(height: 4),
                    Text('Reach our support team directly', style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 12),
                    _ContactRow(
                      icon: Icons.email_outlined,
                      value: 'support@parkintoday.app',
                      onTap: () => _copyAndToast(context, 'support@parkintoday.app', 'Email'),
                    ),
                    const SizedBox(height: 8),
                    _ContactRow(
                      icon: Icons.call_outlined,
                      value: '+91 1800 123 4567',
                      onTap: () => _copyAndToast(context, '+911800 123 4567', 'Phone number'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String value;
  final VoidCallback onTap;
  const _ContactRow({required this.icon, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppTheme.accentDark),
          const SizedBox(width: 10),
          Expanded(child: Text(value, style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text1))),
          const Icon(Icons.copy_rounded, size: 15, color: AppTheme.text3),
        ],
      ),
    );
  }
}

// ─────────────────────────── Legal screens ───────────────────────────

class _LegalScreen extends StatelessWidget {
  final String title;
  final String content;
  const _LegalScreen({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppTheme.text1),
        title: Text(title, style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.15)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        children: [
          Text(
            'Last updated: July 2026',
            style: AppType.sans(fontSize: 12, color: AppTheme.text3, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: AppType.sans(fontSize: 14, color: AppTheme.text2, fontWeight: FontWeight.w500, height: 1.7),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

const _privacyPolicyText = '''
ParkinToday ("we", "our", "us") respects your privacy. This policy explains what information we collect and how we use it.

1. Information We Collect
We collect your name, phone number and approximate location to help you find and book parking spots near you.

2. How We Use Your Information
Your data is used to process bookings, send booking-related alerts, improve app performance and provide customer support.

3. Location Data
We only access your device location while you use the app, and only to show nearby parking availability and directions.

4. Data Sharing
We do not sell your personal data. Information is shared only with parking operators to fulfil a booking, or where required by law.

5. Data Security
We use industry-standard measures to protect your data. Your session and preferences are stored securely on your device.

6. Your Choices
You can update your profile, change notification preferences, or delete your account and all associated data at any time from Settings.

7. Contact Us
For privacy-related questions, reach us at privacy@parkintoday.app.
''';

const _termsText = '''
By using the ParkinToday app, you agree to the following terms.

1. Using the App
You must provide accurate profile information. You are responsible for keeping your account secure.

2. Bookings & Payments
Parking bookings are subject to availability and the pricing shown at the time of booking. Wallet top-ups are non-transferable.

3. Cancellations & Refunds
Cancellation windows and refund eligibility are shown on each booking. Refunds, where applicable, are credited to your wallet or original payment method.

4. Vehicle Responsibility
You are responsible for parking your vehicle safely within the allotted spot. ParkinToday is not liable for damage, loss or theft.

5. Acceptable Use
You agree not to misuse the app, attempt unauthorized access, or interfere with other users' bookings.

6. Changes to These Terms
We may update these terms from time to time. Continued use of the app after changes means you accept the updated terms.

7. Contact Us
Questions about these terms can be sent to legal@parkintoday.app.
''';
