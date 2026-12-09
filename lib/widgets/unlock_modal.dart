import 'package:flutter/material.dart';

class UnlockModalSheet extends StatefulWidget {
  final String bookingId;
  final String slotNumber;

  const UnlockModalSheet({
    super.key,
    required this.bookingId,
    required this.slotNumber,
  });

  static Future<void> show(BuildContext context, {required String bookingId, required String slotNumber}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UnlockModalSheet(bookingId: bookingId, slotNumber: slotNumber),
    );
  }

  @override
  State<UnlockModalSheet> createState() => _UnlockModalSheetState();
}

class _UnlockModalSheetState extends State<UnlockModalSheet> {
  double _dragProgress = 0.0;
  bool _isUnlocked = false;
  String _mode = 'ENTRY'; // 'ENTRY' or 'EXIT'

  void _onHorizontalDragUpdate(DragUpdateDetails details, double maxDrag) {
    if (_isUnlocked) return;
    setState(() {
      _dragProgress = (_dragProgress + details.delta.dx / maxDrag).clamp(0.0, 1.0);
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) async {
    if (_isUnlocked) return;

    if (_dragProgress >= 0.85) {
      // Completed Slide
      setState(() {
        _dragProgress = 1.0;
        _isUnlocked = true;
      });

      // Feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_mode == 'ENTRY'
              ? 'Slot ${widget.slotNumber} Unlocked! Barrier lowered.'
              : 'Slot ${widget.slotNumber} Unlocked! Safe departure.'),
          backgroundColor: _mode == 'ENTRY' ? const Color(0xFF25D9E6) : const Color(0xFFFFB020),
        ),
      );

      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      if (_mode == 'ENTRY') {
        setState(() {
          _mode = 'EXIT';
          _isUnlocked = false;
          _dragProgress = 0.0;
        });
      }
    } else {
      // Snap back elastically
      setState(() {
        _dragProgress = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEntry = _mode == 'ENTRY';
    final accentColor = isEntry ? const Color(0xFF25D9E6) : const Color(0xFFFFB020);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: const Color(0xFF141D27).withOpacity(0.85),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: Colors.white.withOpacity(0.12), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black87,
            blurRadius: 40,
            spreadRadius: 8,
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Close button (top right)
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white70, size: 18),
              ),
            ),
          ),

          // Top Centered Brand Logo
          Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accentColor.withOpacity(0.8), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.4),
                      blurRadius: 22,
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF0F1720),
                      child: Icon(Icons.local_parking, color: accentColor, size: 36),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                  children: [
                    const TextSpan(text: 'Parkin', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'Today', style: TextStyle(color: accentColor)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF16C47F),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Connected',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),

          const SizedBox(height: 40),

          // Slide to Unlock Track
          LayoutBuilder(
            builder: (context, constraints) {
              const trackHeight = 68.0;
              const thumbSize = 56.0;
              final maxDrag = constraints.maxWidth - thumbSize - 12;

              return Container(
                height: trackHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1720).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(trackHeight / 2),
                  border: Border.all(
                    color: _isUnlocked ? const Color(0xFF16C47F) : Colors.white.withOpacity(0.12),
                    width: 1.5,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Fill Progress
                    Container(
                      width: thumbSize + 12 + (_dragProgress * maxDrag),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(trackHeight / 2),
                        color: _isUnlocked
                            ? const Color(0xFF16C47F)
                            : accentColor.withOpacity(0.3),
                      ),
                    ),

                    // Shimmer Track Text
                    Center(
                      child: Opacity(
                        opacity: (1.0 - _dragProgress * 1.5).clamp(0.0, 1.0),
                        child: Text(
                          _isUnlocked
                              ? 'UNLOCKED!'
                              : (isEntry ? 'SLIDE TO UNLOCK >>' : 'SLIDE TO EXIT >>'),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),

                    // Draggable Thumb
                    Positioned(
                      left: 6 + (_dragProgress * maxDrag),
                      child: GestureDetector(
                        onHorizontalDragUpdate: (details) => _onHorizontalDragUpdate(details, maxDrag),
                        onHorizontalDragEnd: _onHorizontalDragEnd,
                        child: Container(
                          width: thumbSize,
                          height: thumbSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: isEntry
                                  ? [const Color(0xFF25D9E6), const Color(0xFF18BFD1)]
                                  : [const Color(0xFFFFB020), const Color(0xFFE58E00)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withOpacity(0.55),
                                blurRadius: 15,
                                spreadRadius: 2,
                              )
                            ],
                          ),
                          child: Icon(
                            _isUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                            color: Colors.black,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 18),
          Text(
            isEntry ? 'Slide right to lower parking barrier' : 'Slide right to exit space',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
