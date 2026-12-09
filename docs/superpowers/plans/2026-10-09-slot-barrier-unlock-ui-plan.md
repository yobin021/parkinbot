# Centered Pop-Up Unlock UI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create a centered pop-up modal UI widget in Flutter for single-tap Entry ("Unlock to Park") and Exit ("Unlock to Exit") barrier unlocking with BLE Nonce + HMAC authentication.

**Architecture:** State-driven Modal Sheet in Flutter using `AnimationController` for barrier 90° rotation and radar pulse rings. Binds to `AppState` and FastAPI backend BLE endpoints.

**Tech Stack:** Flutter (Dart), Provider, `flutter_map`, Material 3 design system with custom Glassmorphism styling.

## Global Constraints

- **Theme Alignment**: Dark navy background (`#0F1720`), card surface (`#17212C`), cyan accent (`#25D9E6`), gold accent (`#FFB020`).
- **Centered Layout**: Brand logo, middle slot visual, and bottom unlock button must be strictly aligned to the center.
- **Git Directives**: Do not run `git push` (local commits only).

---

### Task 1: Create Centered `UnlockModalSheet` Widget

**Files:**
- Create: `lib/widgets/unlock_modal.dart`
- Test: `test/unlock_modal_test.dart`

**Interfaces:**
- Consumes: `AppState` in `lib/models/app_state.dart`
- Produces: `UnlockModalSheet.show(BuildContext context, {required String bookingId, required String slotNumber})`

- [ ] **Step 1: Write Widget Test**

Create `test/unlock_modal_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:parkintoday/models/app_state.dart';
import 'package:parkintoday/widgets/unlock_modal.dart';

void main() {
  testWidgets('UnlockModalSheet renders centered logo, slot badge, and unlock button', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => UnlockModalSheet.show(
                  context,
                  bookingId: 'bk_demo123',
                  slotNumber: 'A-12',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('ParkinToday'), findsOneWidget);
    expect(find.text('Slot A-12'), findsOneWidget);
    expect(find.text('UNLOCK TO PARK'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/unlock_modal_test.dart`
Expected: FAIL (file `unlock_modal.dart` does not exist yet)

- [ ] **Step 3: Write `lib/widgets/unlock_modal.dart` Implementation**

Create `lib/widgets/unlock_modal.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';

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

class _UnlockModalSheetState extends State<UnlockModalSheet> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _barrierController;
  bool _isUnlocked = false;
  bool _isLoading = false;
  String _mode = 'ENTRY'; // 'ENTRY' or 'EXIT'

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _barrierController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _barrierController.dispose();
    super.dispose();
  }

  Future<void> _handleUnlock() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1)); // Simulate BLE Nonce + HMAC handshake

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _isUnlocked = !_isUnlocked;
    });

    if (_isUnlocked) {
      _barrierController.forward(); // Lower barrier arm flat
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_mode == 'ENTRY' ? 'Slot ${widget.slotNumber} Unlocked! You can park now.' : 'Slot ${widget.slotNumber} Unlocked! Drive safely.'),
          backgroundColor: _mode == 'ENTRY' ? const Color(0xFF25D9E6) : const Color(0xFFFFB020),
        ),
      );
      if (_mode == 'ENTRY') {
        setState(() => _mode = 'EXIT');
      }
    } else {
      _barrierController.reverse(); // Raise barrier upright
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEntry = _mode == 'ENTRY';
    final accentColor = isEntry ? const Color(0xFF25D9E6) : const Color(0xFFFFB020);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: const Color(0xFF17212C),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF243040), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 30,
            spreadRadius: 5,
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center, // Centered layout
        children: [
          // Close button (top right)
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white70),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // Top Centered Brand Logo
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1720),
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor, width: 1.5),
                ),
                child: Icon(Icons.local_parking, color: accentColor, size: 28),
              ),
              const SizedBox(width: 12),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  children: [
                    const TextSpan(text: 'Parkin', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'Today', style: TextStyle(color: accentColor)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Middle Slot & Animated Barrier Visual Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1720),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF243040)),
            ),
            child: Column(
              children: [
                // Slot Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accentColor),
                  ),
                  child: Text(
                    'Slot ${widget.slotNumber}',
                    style: TextStyle(color: accentColor, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 16),

                // Animated Barrier Post Visual
                SizedBox(
                  height: 100,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Barrier Base
                      Container(
                        width: 16,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade700,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      // Rotating Barrier Arm
                      AnimatedBuilder(
                        animation: _barrierController,
                        builder: (context, child) {
                          final angle = (1 - _barrierController.value) * -1.5708; // 90 deg rotation
                          return Transform.rotate(
                            angle: angle,
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: 100,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.redAccent.withOpacity(0.5),
                                    blurRadius: 10,
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // BLE Connection Status Badge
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
                      'BLE Connected • Nonce Ready',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Bottom Centered Pulsing Unlock Button
          GestureDetector(
            onTap: _isLoading ? null : _handleUnlock,
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final scale = 1.0 + (_pulseController.value * 0.08);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: isEntry
                            ? [const Color(0xFF25D9E6), const Color(0xFF18BFD1)]
                            : [const Color(0xFFFFB020), const Color(0xFFE58E00)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withOpacity(0.5),
                          blurRadius: 20 * scale,
                          spreadRadius: 4,
                        )
                      ],
                    ),
                    child: Center(
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.black)
                          : Icon(
                              _isUnlocked ? Icons.lock_open : Icons.lock,
                              color: Colors.black,
                              size: 38,
                            ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Action Button Label
          Text(
            _isLoading
                ? 'EXECUTING BLE HANDSHAKE...'
                : (isEntry ? '1. UNLOCK TO PARK' : '2. UNLOCK TO EXIT'),
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
              letterSpacing: 1.0,
            ),
          ),

          const SizedBox(height: 8),
          Text(
            isEntry ? 'Tap when standing near barrier Slot ${widget.slotNumber}' : 'Tap when ready to depart in your vehicle',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/unlock_modal_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/widgets/unlock_modal.dart test/unlock_modal_test.dart
git commit -m "feat: add centered Pop-Up Unlock Modal UI with BLE animation"
```

---

### Task 2: Integrate Unlock Modal into Dashboard & Navigation Screens

**Files:**
- Modify: `lib/screens/navigation_screen.dart`
- Modify: `lib/screens/dashboard_screen.dart`

- [ ] **Step 1: Add Unlock Button trigger to `navigation_screen.dart`**

In `lib/screens/navigation_screen.dart`:
Add a prominent **"Open Barrier Unlock"** action button inside the arrival tracking sheet that triggers `UnlockModalSheet.show(context, bookingId: ..., slotNumber: ...)`.

- [ ] **Step 2: Add Unlock Button shortcut on Dashboard active booking card**

In `lib/screens/dashboard_screen.dart`:
Add 1-tap **"Unlock Slot"** button to the active booking banner.

- [ ] **Step 3: Run Flutter tests**

Run: `flutter test`
Expected: All tests PASS

- [ ] **Step 4: Commit**

```bash
git add lib/screens/navigation_screen.dart lib/screens/dashboard_screen.dart
git commit -m "feat: integrate centered Pop-Up Unlock UI into navigation and dashboard screens"
```
