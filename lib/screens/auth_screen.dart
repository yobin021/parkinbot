import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'profile_setup_screen.dart';
import 'main_shell.dart';

enum _AuthStep { phone, otp }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  _AuthStep _step = _AuthStep.phone;

  final _phoneCtrl = TextEditingController();
  final _otpCtrls  = List.generate(6, (_) => TextEditingController());
  final _otpFocuses= List.generate(6, (_) => FocusNode());

  bool _loading  = false;
  String _otpErr = '';
  int _seconds   = 30;
  bool _timerRunning = false;

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  static const String _demoOtp = '123456';

  bool get _phoneValid => _phoneCtrl.text.length == 10;
  bool get _otpComplete => _otpCtrls.every((c) => c.text.length == 1);

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInCubic);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _phoneCtrl.dispose();
    for (final c in _otpCtrls) c.dispose();
    for (final f in _otpFocuses) f.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    setState(() { _loading = true; });

    // Simulate API call to send OTP
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    setState(() {
      _loading = false;
      _step = _AuthStep.otp;
      _seconds = 30;
      _otpErr = '';
      for (final c in _otpCtrls) c.clear();
    });
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _otpFocuses[0].requestFocus());
  }

  void _startTimer() {
    if (_timerRunning) return;
    _timerRunning = true;
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() { if (_seconds > 0) _seconds--; });
      if (_seconds == 0) { _timerRunning = false; return false; }
      return true;
    });
  }

  Future<void> _handleVerify() async {
    final entered = _otpCtrls.map((c) => c.text).join();
    if (entered != _demoOtp) {
      setState(() { _otpErr = 'Incorrect code. Demo code is $_demoOtp'; });
      return;
    }

    setState(() { _loading = true; _otpErr = ''; });
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    
    final appState = context.read<AppState>();
    final phone = _phoneCtrl.text.trim();

    // Check if user exists
    final isExisting = phone.startsWith('9') && phone.length == 10;
    
    setState(() { _loading = false; });

    if (isExisting) {
      appState.login(phone);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ProfileSetupScreen(
            phone: phone,
            name: '', // User will fill this in setup
          ),
        ),
      );
    }
  }

  void _otpChanged(String val, int idx) {
    final digit = val.replaceAll(RegExp(r'[^0-9]'), '');
    _otpCtrls[idx].text = digit.isEmpty ? '' : digit[digit.length - 1];
    _otpCtrls[idx].selection = TextSelection.collapsed(offset: _otpCtrls[idx].text.length);
    if (digit.isNotEmpty && idx < 5) _otpFocuses[idx + 1].requestFocus();
    if (_otpErr.isNotEmpty) setState(() => _otpErr = '');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      body: Column(
        children: [
          // ── Dark Hero Header ──
          Expanded(
            flex: 2,
            child: SafeArea(
              bottom: false,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLogo(),
                      const SizedBox(height: 28),
                      if (_step == _AuthStep.phone) ...[
                        Text(
                          'Park smarter,\nnot harder.',
                          style: AppType.sans(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.4,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Find, book & manage parking\nall in one place.',
                          style: AppType.sans(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.55),
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Check your SMS.',
                          style: AppType.sans(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: TextSpan(children: [
                            TextSpan(
                              text: 'OTP sent to ',
                              style: AppType.sans(fontSize: 14, color: Colors.white.withOpacity(0.55), fontWeight: FontWeight.w500),
                            ),
                            TextSpan(
                              text: '+91 ${_phoneCtrl.text}',
                              style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.accent),
                            ),
                          ]),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── White form card ──
          Expanded(
            flex: 3,
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_step == _AuthStep.phone) ..._buildPhoneStep(),
                      if (_step == _AuthStep.otp) ..._buildOtpStep(),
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

  Widget _buildLogo() => Row(
    children: [
      Container(
        width: 44, height: 44,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppTheme.accent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.accent.withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Image.asset('assets/logo.jpg', fit: BoxFit.cover),
      ),
      const SizedBox(width: 12),
      RichText(
        text: TextSpan(children: [
          TextSpan(
            text: 'Parkin',
            style: AppType.sans(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.2),
          ),
          TextSpan(
            text: 'Today',
            style: AppType.sans(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.accent, letterSpacing: -0.2),
          ),
        ]),
      ),
    ],
  );

  List<Widget> _buildPhoneStep() => [
    Text(
      'Enter your mobile number',
      style: AppType.sans(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.2),
    ),
    const SizedBox(height: 6),
    Text(
      'We\'ll send a one-time code to verify',
      style: AppType.sans(fontSize: 14, color: AppTheme.text2, fontWeight: FontWeight.w500),
    ),
    const SizedBox(height: 28),

    Text(
      'Mobile number',
      style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text1),
    ),
    const SizedBox(height: 8),
    Row(children: [
      Container(
        height: 56, padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.card,
          border: Border.all(color: AppTheme.border, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            '+91',
            style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.text1),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: TextFormField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.text1, letterSpacing: 1.5),
          decoration: const InputDecoration(
            hintText: '98765 43210',
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
    ]),

    const SizedBox(height: 28),

    SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _phoneValid && !_loading ? _handleContinue : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accent,
          foregroundColor: AppTheme.darkBg,
          disabledBackgroundColor: AppTheme.border,
          disabledForegroundColor: AppTheme.text3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: AppTheme.darkBg, strokeWidth: 2.5))
            : Text(
                'Continue  →',
                style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700),
              ),
      ),
    ),

    const SizedBox(height: 20),
    Center(
      child: Text(
        'By continuing, you agree to our Terms & Privacy Policy.',
        style: AppType.sans(fontSize: 12, color: AppTheme.text3, fontWeight: FontWeight.w500),
        textAlign: TextAlign.center,
      ),
    ),
  ];

  List<Widget> _buildOtpStep() => [
    Text(
      'Verify your number',
      style: AppType.sans(fontSize: 28, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.2),
    ),
    const SizedBox(height: 8),
    RichText(
      text: TextSpan(children: [
        TextSpan(
          text: 'Enter the 6-digit code sent to ',
          style: AppType.sans(fontSize: 14, color: AppTheme.text2, fontWeight: FontWeight.w500),
        ),
        TextSpan(
          text: '+91 ${_phoneCtrl.text}',
          style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.text1),
        ),
      ]),
    ),
    const SizedBox(height: 24),

    // Demo banner
    Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.infoBg,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppTheme.infoFg, size: 18),
          const SizedBox(width: 8),
          Text(
            'Demo code is $_demoOtp',
            style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.infoFg),
          ),
        ],
      ),
    ),
    const SizedBox(height: 32),

    // OTP boxes
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (i) => _OtpBox(
        controller: _otpCtrls[i],
        focusNode: _otpFocuses[i],
        onChanged: (v) => _otpChanged(v, i),
        onBackspace: () {
          if (_otpCtrls[i].text.isEmpty && i > 0) {
            _otpFocuses[i - 1].requestFocus();
            _otpCtrls[i - 1].clear();
            setState(() {});
          }
        },
      )),
    ),

    if (_otpErr.isNotEmpty) ...[
      const SizedBox(height: 16),
      Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.red, size: 16),
          const SizedBox(width: 6),
          Text(
            _otpErr,
            style: AppType.sans(fontSize: 13, color: AppTheme.red, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ],

    const SizedBox(height: 24),
    Center(
      child: _seconds > 0
          ? Text(
              'Resend code in 0:${_seconds.toString().padLeft(2, '0')}',
              style: AppType.sans(fontSize: 14, color: AppTheme.text2, fontWeight: FontWeight.w500),
            )
          : GestureDetector(
              onTap: () { setState(() => _seconds = 30); _startTimer(); },
              child: Text(
                'Resend code',
                style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.accentDark),
              ),
            ),
    ),

    const SizedBox(height: 40),
    SizedBox(
      width: double.infinity, height: 54,
      child: ElevatedButton(
        onPressed: _otpComplete && !_loading ? _handleVerify : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accent,
          foregroundColor: AppTheme.text1,
          disabledBackgroundColor: AppTheme.border,
          disabledForegroundColor: AppTheme.text3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: AppTheme.text1, strokeWidth: 2.5))
            : Text(
                'Verify & Continue',
                style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700),
              ),
      ),
    ),

    const SizedBox(height: 16),
    Center(
      child: TextButton(
        onPressed: () => setState(() { _step = _AuthStep.phone; _otpErr = ''; }),
        child: Text(
          'Change mobile number',
          style: AppType.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text2),
        ),
      ),
    ),
  ];
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;
  const _OtpBox({required this.controller, required this.focusNode, required this.onChanged, required this.onBackspace});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 46,
    height: 56,
    child: KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: (e) {
        if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.backspace && controller.text.isEmpty) {
          onBackspace();
        }
      },
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: AppType.sans(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.text1),
        decoration: InputDecoration(
          counterText: '',
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: controller.text.isEmpty ? AppTheme.border : AppTheme.accentDark, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.accentDark, width: 2),
          ),
        ),
        onChanged: onChanged,
      ),
    ),
  );
}
