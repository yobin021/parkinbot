import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Brand palette for the slot-barrier screens. High contrast for outdoor use.
class BarrierColors {
  BarrierColors._();

  static const teal = Color(0xFF138A8F);
  static const tealDark = Color(0xFF0F6F73);
  static const tealSurface = Color(0xFFE3F3F3);

  static const ink = Color(0xFF1F2428);
  static const slate = Color(0xFF4A525A);
  static const grey = Color(0xFF8F98A1);
  static const line = Color(0xFFE6E9EC);
  static const paper = Color(0xFFF4F6F7);

  static const red = Color(0xFFC0392B);
  static const amber = Color(0xFFC98A12);
  static const green = Color(0xFF1E8E5A);
}

class BarrierTheme {
  BarrierTheme._();

  static const double minTouch = 48;

  /// Space Grotesk with tabular digits, for telemetry and timers.
  static TextStyle mono({double size = 16, FontWeight weight = FontWeight.w600, Color? color}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static ThemeData of(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: BarrierColors.teal,
      brightness: b,
    ).copyWith(
      primary: dark ? const Color(0xFF4FC3C7) : BarrierColors.teal,
      onPrimary: dark ? BarrierColors.ink : Colors.white,
      primaryContainer: dark ? BarrierColors.tealDark : BarrierColors.tealSurface,
      onPrimaryContainer: dark ? Colors.white : BarrierColors.tealDark,
      error: BarrierColors.red,
      surface: dark ? BarrierColors.ink : Colors.white,
      onSurface: dark ? BarrierColors.paper : BarrierColors.ink,
      onSurfaceVariant: dark ? const Color(0xFFB8C0C7) : BarrierColors.slate,
      outline: dark ? BarrierColors.slate : BarrierColors.grey,
      outlineVariant: dark ? const Color(0xFF353C42) : BarrierColors.line,
      surfaceContainerLowest: dark ? const Color(0xFF15191C) : BarrierColors.paper,
    );
    final text = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData(brightness: b).textTheme,
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    const minSize = Size(minTouch, minTouch);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final btnText = GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: dark ? const Color(0xFF15191C) : BarrierColors.paper,
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF15191C) : BarrierColors.paper,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
            fontSize: 18, fontWeight: FontWeight.w700, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: minSize, shape: shape, textStyle: btnText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minSize,
          shape: shape,
          textStyle: btnText,
          side: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: minSize)),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: minSize)),
      chipTheme: ChipThemeData(
        labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: scheme.surface,
      ),
    );
  }
}

/// Wraps barrier screens in the barrier theme without touching the app theme.
class BarrierThemed extends StatelessWidget {
  const BarrierThemed({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme(data: BarrierTheme.of(Theme.of(context).brightness), child: child);
}
