import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'auth_screen.dart';
import 'main_shell.dart';

// ── Brand palette ──
const Color _kCyan = Color(0xFF00B4D8);
const Color _kCyanLight = Color(0xFF63F3FF);
const Color _kSlate = Color(0xFF0F1720);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // ── Phase 1: Logo draw-in (0.0s – 1.0s) ──
  late final AnimationController _logoDrawCtrl;
  late final Animation<double> _logoDrawProgress;

  // ── Phase 2: Pin drop + glow (0.6s – 1.4s) ──
  late final AnimationController _pinCtrl;
  late final Animation<double> _pinTranslateY;
  late final Animation<double> _pinScale;

  // ── Phase 3: Brand text reveal (1.0s – 1.8s) ──
  late final AnimationController _textCtrl;
  late final Animation<double> _textOpacity;
  late final Animation<double> _textTranslateY;
  late final Animation<double> _textLetterSpacing;

  // ── Phase 4: Tagline + loading dots (1.4s – 2.2s) ──
  late final AnimationController _taglineCtrl;
  late final Animation<double> _taglineOpacity;

  late final AnimationController _dotCtrl;
  late final Animation<double> _dotOpacity;
  late final Animation<double> _dotScale;

  // ── Phase 5: Exit zoom + fade (2.0s – 2.5s) ──
  late final AnimationController _exitCtrl;
  late final Animation<double> _exitScale;
  late final Animation<double> _exitOpacity;

  // ── Ambient background glow ──
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowPulse;

  @override
  void initState() {
    super.initState();

    // Logo fingerprint draws itself stroke-by-stroke
    _logoDrawCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _logoDrawProgress = CurvedAnimation(parent: _logoDrawCtrl, curve: Curves.easeInOutCubic);

    // Map pin drops with a bouncy settle
    _pinCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _pinTranslateY = Tween<double>(begin: -320, end: 0).animate(CurvedAnimation(parent: _pinCtrl, curve: Curves.elasticOut));
    _pinScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.15), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _pinCtrl, curve: Curves.easeOut));

    // Brand text slides up + letter-spacing expands
    _textCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _textOpacity = CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut);
    _textTranslateY = Tween<double>(begin: 30.0, end: 0.0).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));
    _textLetterSpacing = Tween<double>(begin: 6.0, end: -0.3).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));

    // Tagline fades in softly
    _taglineCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _taglineOpacity = CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeInOut);

    // Loading dots pulse
    _dotCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _dotOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _dotCtrl, curve: const Interval(0.0, 0.3)));
    _dotScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 30),
    ]).animate(_dotCtrl);

    // Exit — zoom forward + fade
    _exitCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _exitScale = Tween<double>(begin: 1.0, end: 1.12).animate(CurvedAnimation(parent: _exitCtrl, curve: Curves.easeOutCubic));
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(parent: _exitCtrl, curve: Curves.easeOutCubic));

    // Ambient glow pulse (loops)
    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    _glowPulse = Tween<double>(begin: 0.6, end: 1.0).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    _runSequence();
  }

  Future<void> _runSequence() async {
    // Phase 1: Logo draws in
    _logoDrawCtrl.forward();

    // Phase 2: Pin drops after logo starts forming
    Future.delayed(const Duration(milliseconds: 550), () {
      if (mounted) _pinCtrl.forward();
    });

    // Phase 3: Brand text reveals
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      _textCtrl.forward();
    });

    // Phase 4: Tagline + dots
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      _taglineCtrl.forward();
      _dotCtrl.forward();
    });

    // Phase 5: Transition to app
    await Future.delayed(const Duration(milliseconds: 2100));
    if (!mounted) return;

    final appState = context.read<AppState>();
    final locationFuture = appState.determinePosition();

    await _exitCtrl.forward().orCancel;
    if (!mounted) return;

    await locationFuture;
    if (!appState.isInitialized) {
      await Future.doWhile(() => Future.delayed(const Duration(milliseconds: 100)).then((_) => !appState.isInitialized));
    }
    if (!mounted) return;

    final target = appState.isLoggedIn ? const MainShell() : const AuthScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _logoDrawCtrl.dispose();
    _pinCtrl.dispose();
    _textCtrl.dispose();
    _taglineCtrl.dispose();
    _dotCtrl.dispose();
    _exitCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kSlate,
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _logoDrawCtrl, _pinCtrl, _textCtrl, _taglineCtrl, _dotCtrl, _exitCtrl, _glowCtrl,
        ]),
        builder: (context, _) {
          return Opacity(
            opacity: _exitOpacity.value,
            child: Transform.scale(
              scale: _exitScale.value,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // ── Gradient background ──
                  _buildBackground(),

                  // ── Center content ──
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo cluster
                        SizedBox(
                          width: 150,
                          height: 150,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              // Glow behind logo
                              Positioned(
                                left: -30, top: -30,
                                child: Container(
                                  width: 210, height: 210,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        _kCyan.withOpacity(0.25 * _glowPulse.value),
                                        _kCyan.withOpacity(0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Fingerprint "P" mark
                              CustomPaint(
                                size: const Size(150, 150),
                                painter: _FingerprintPainter(
                                  progress: _logoDrawProgress.value,
                                  color: _kCyan,
                                ),
                              ),
                              // Map pin drop
                              Positioned(
                                left: 88,
                                top: 82,
                                child: Transform.translate(
                                  offset: Offset(0, _pinTranslateY.value),
                                  child: Transform.scale(
                                    scale: _pinScale.value,
                                    child: CustomPaint(
                                      size: const Size(28, 28),
                                      painter: _PinPainter(fill: _kCyan, hole: _kSlate),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── Brand name ──
                        ClipRect(
                          child: Opacity(
                            opacity: _textOpacity.value,
                            child: Transform.translate(
                              offset: Offset(0, _textTranslateY.value),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'ParkIn',
                                      style: AppType.sans(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: _textLetterSpacing.value,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Today',
                                      style: AppType.sans(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: _kCyan,
                                        letterSpacing: _textLetterSpacing.value,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // ── Tagline ──
                        Opacity(
                          opacity: _taglineOpacity.value,
                          child: Text(
                            'Find. Park. Go.',
                            style: AppType.sans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withOpacity(0.6),
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),

                        // ── Loading dots ──
                        Opacity(
                          opacity: _dotOpacity.value,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(3, (i) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Transform.scale(
                                  scale: _dotScale.value,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: _kCyan.withOpacity(0.7),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              );
                            }),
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
    );
  }

  /// Gradient background with subtle animated radial glow + grid pattern.
  Widget _buildBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _kSlate,
            const Color(0xFF132A36),
            _kSlate,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Animated radial glow top-right
          Positioned(
            top: -80, right: -80,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _kCyan.withOpacity(0.12 * _glowPulse.value),
                    _kCyan.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          // Animated radial glow bottom-left
          Positioned(
            bottom: -100, left: -60,
            child: Container(
              width: 280, height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _kCyanLight.withOpacity(0.08 * _glowPulse.value),
                    _kCyanLight.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          // Subtle grid pattern (map-like)
          CustomPaint(
            painter: _GridPainter(color: _kCyan.withOpacity(0.04)),
          ),
        ],
      ),
    );
  }
}

/// Draws the fingerprint-style "P" mark stroke-by-stroke.
class _FingerprintPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _FingerprintPainter({required this.progress, required this.color});

  static Path _path1() => Path()
    ..moveTo(90, 145)
    ..lineTo(90, 75)
    ..arcToPoint(const Offset(105, 90), radius: const Radius.circular(15), largeArc: true, clockwise: true)
    ..lineTo(90, 90);

  static Path _path2() => Path()
    ..moveTo(75, 135)
    ..lineTo(75, 75)
    ..arcToPoint(const Offset(115, 102), radius: const Radius.circular(30), largeArc: true, clockwise: true);

  static Path _path3() => Path()
    ..moveTo(105, 160)
    ..arcToPoint(const Offset(60, 115), radius: const Radius.circular(45), largeArc: false, clockwise: true)
    ..lineTo(60, 75)
    ..arcToPoint(const Offset(125, 110), radius: const Radius.circular(45), largeArc: true, clockwise: true);

  Path _partial(Path full, double progress) {
    final result = Path();
    if (progress <= 0) return result;
    final metrics = full.computeMetrics().toList();
    double total = 0;
    for (final m in metrics) {
      total += m.length;
    }
    double target = total * progress.clamp(0.0, 1.0);
    for (final m in metrics) {
      if (target <= 0) break;
      final take = target > m.length ? m.length : target;
      result.addPath(m.extractPath(0, take), Offset.zero);
      target -= take;
    }
    return result;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);

    // Glow under the strokes
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    canvas.drawPath(_partial(_path1(), progress), glowPaint);
    canvas.drawPath(_partial(_path2(), progress), glowPaint);
    canvas.drawPath(_partial(_path3(), progress), glowPaint);

    // Main strokes
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    canvas.drawPath(_partial(_path1(), progress), paint);
    canvas.drawPath(_partial(_path2(), progress), paint);
    canvas.drawPath(_partial(_path3(), progress), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FingerprintPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Map-pin teardrop shape with a "hole" matching the background.
class _PinPainter extends CustomPainter {
  final Color fill;
  final Color hole;
  const _PinPainter({required this.fill, required this.hole});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);

    final path = Path()
      ..moveTo(12, 2)
      ..cubicTo(8.13, 2, 5, 5.13, 5, 9)
      ..cubicTo(5, 14.25, 12, 22, 12, 22)
      ..cubicTo(12, 22, 19, 14.25, 19, 9)
      ..cubicTo(19, 5.13, 15.87, 2, 12, 2)
      ..close();

    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawCircle(const Offset(12, 9), 3.5, Paint()..color = hole);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PinPainter oldDelegate) => oldDelegate.fill != fill || oldDelegate.hole != hole;
}

/// Subtle map-grid pattern for the background.
class _GridPainter extends CustomPainter {
  final Color color;
  const _GridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const spacing = 32.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => oldDelegate.color != color;
}
