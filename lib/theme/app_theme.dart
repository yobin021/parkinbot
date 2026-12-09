import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography for ParkinToday.
///
/// Plus Jakarta Sans is the same family the original React Native build used.
/// Its round, geometric letterforms and circular counters echo the P and the
/// location pin in the logo, so the type and the mark feel drawn together.
///
/// Weight ladder (the font tops out at 800, so 900 is never used):
///   400  running text            500  secondary text, captions
///   600  labels, list titles     700  headings, prices, buttons
///   800  hero numbers and the wordmark only
///
/// Size scale: 10 · 11 · 12 · 13 · 14 · 15 · 16 · 18 · 20 · 22 · 24 · 28 · 32 · 40
class AppType {
  AppType._();

  /// Use this everywhere instead of calling GoogleFonts directly, so the
  /// typeface can be changed in exactly one place.
  static final sans = GoogleFonts.plusJakartaSans;

  /// A second, distinct voice reserved for money and hero numerals — the
  /// figures a driver actually scans for (fare due, wallet balance, PIN
  /// digits, countdown clocks). Space Grotesk's flat-sided digits and
  /// slightly mechanical rhythm read as "a meter", not "a label", so the
  /// number that matters is never competing stylistically with the UI text
  /// sitting next to it. Everything else stays in [sans].
  static final display = GoogleFonts.spaceGrotesk;

  /// Tabular (equal-width) figures set in [display]. Use for anything that
  /// changes or is compared in a column: fares, countdowns, wallet balance,
  /// promo codes, PIN digits. Digits stay put instead of jittering as the
  /// values tick, and read visually distinct from surrounding UI copy.
  static TextStyle figures({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// The full Material text theme. [strong] is headings and primary text,
  /// [medium] is secondary text, [soft] is captions and hints.
  static TextTheme textTheme(Color strong, Color medium, Color soft) => TextTheme(
        displayLarge: sans(fontSize: 32, fontWeight: FontWeight.w700, color: strong, height: 1.15, letterSpacing: -0.4),
        displayMedium: sans(fontSize: 28, fontWeight: FontWeight.w700, color: strong, height: 1.15, letterSpacing: -0.3),
        displaySmall: sans(fontSize: 24, fontWeight: FontWeight.w700, color: strong, height: 1.2, letterSpacing: -0.2),
        headlineLarge: sans(fontSize: 22, fontWeight: FontWeight.w700, color: strong, height: 1.2, letterSpacing: -0.2),
        headlineMedium: sans(fontSize: 20, fontWeight: FontWeight.w700, color: strong, height: 1.25, letterSpacing: -0.15),
        headlineSmall: sans(fontSize: 18, fontWeight: FontWeight.w700, color: strong, height: 1.25, letterSpacing: -0.1),
        titleLarge: sans(fontSize: 16, fontWeight: FontWeight.w700, color: strong, height: 1.3),
        titleMedium: sans(fontSize: 15, fontWeight: FontWeight.w600, color: strong, height: 1.3),
        titleSmall: sans(fontSize: 13, fontWeight: FontWeight.w600, color: strong, height: 1.3),
        bodyLarge: sans(fontSize: 15, fontWeight: FontWeight.w400, color: strong, height: 1.5),
        bodyMedium: sans(fontSize: 13, fontWeight: FontWeight.w400, color: medium, height: 1.5),
        bodySmall: sans(fontSize: 12, fontWeight: FontWeight.w400, color: soft, height: 1.4),
        labelLarge: sans(fontSize: 14, fontWeight: FontWeight.w600, color: strong),
        labelMedium: sans(fontSize: 12, fontWeight: FontWeight.w600, color: medium),
        labelSmall: sans(fontSize: 11, fontWeight: FontWeight.w600, color: soft, letterSpacing: 0.2),
      );
}

class AppTheme {
  // ── Brand Color Palette ──
  static const Color accent = Color(0xFF25D9E6);
  static const Color accentDark = Color(0xFF18BFD1);
  static const Color accentLight = Color(0xFF63F3FF);
  static const Color bg = Color(0xFFF6FAFB);
  static const Color card = Color(0xFFFFFFFF);
  static const Color darkBg = Color(0xFF0F1720);
  static const Color text1 = Color(0xFF16232E);
  static const Color text2 = Color(0xFF64748B);
  static const Color text3 = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2EDF2);
  
  // Status Colors
  static const Color green = Color(0xFF16C47F);
  static const Color amber = Color(0xFFFFB020);
  static const Color red = Color(0xFFE53935);

  // Service Specific Accent Colors (Premium Custom Palette)
  static const Color parkingFg = Color(0xFF18BFD1);
  static const Color parkingBg = Color(0xFFE6FCFD);
  static const Color bookFg = Color(0xFF16C47F);
  static const Color bookBg = Color(0xFFE8FDF5);
  static const Color challanFg = Color(0xFFE53935);
  static const Color challanBg = Color(0xFFFEECEB);
  static const Color historyFg = Color(0xFF18BFD1); // Changed to match app brand
  static const Color historyBg = Color(0xFFE6FCFD);
  static const Color infoFg = Color(0xFF0EA5E9);
  static const Color infoBg = Color(0xFFF0F9FF);
  static const Color valetFg = Color(0xFFF59E0B);
  static const Color valetBg = Color(0xFFFEF3C7);
  static const Color offersFg = Color(0xFFEC4899);
  static const Color offersBg = Color(0xFFFDF2F8);

  static ThemeData get theme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        background: bg,
        surface: card,
        primary: accent,
        onPrimary: text1,
        secondary: darkBg,
        onSecondary: Colors.white,
        error: red,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: AppType.textTheme(text1, text2, text3),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: AppType.sans(
          fontSize: 18, fontWeight: FontWeight.w700, color: text1, letterSpacing: -0.1,
        ),
        iconTheme: const IconThemeData(color: text1),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: text1,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: AppType.sans(
            fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: accent, width: 2),
        ),
        hintStyle: AppType.sans(color: text3, fontSize: 14, fontWeight: FontWeight.w400),
        labelStyle: AppType.sans(color: text2, fontSize: 13, fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1.5),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: card,
        selectedItemColor: accentDark,
        unselectedItemColor: text3,
        selectedLabelStyle: AppType.sans(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppType.sans(fontSize: 11, fontWeight: FontWeight.w500),
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 0),
    );
  }

  static ThemeData get darkTheme {
    const dBg = darkBg;
    const dCard = Color(0xFF17212C);
    const dBorder = Color(0xFF243040);
    const dText1 = Color(0xFFF1F5F9);
    const dText2 = Color(0xFF94A3B8);
    const dText3 = Color(0xFF64748B);

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        background: dBg,
        surface: dCard,
        primary: accent,
        onPrimary: text1,
        secondary: accentLight,
        onSecondary: text1,
        error: red,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: dBg,
      textTheme: AppType.textTheme(dText1, dText2, dText3),
      appBarTheme: AppBarTheme(
        backgroundColor: dCard,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: dText1, letterSpacing: -0.1),
        iconTheme: const IconThemeData(color: dText1),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: text1,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: dBorder, width: 1.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: dBorder, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: accent, width: 2)),
        hintStyle: AppType.sans(color: dText3, fontSize: 14, fontWeight: FontWeight.w400),
        labelStyle: AppType.sans(color: dText2, fontSize: 13, fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: dCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: dBorder, width: 1.5)),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: dCard,
        selectedItemColor: accentLight,
        unselectedItemColor: dText3,
        selectedLabelStyle: AppType.sans(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppType.sans(fontSize: 11, fontWeight: FontWeight.w500),
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      dividerTheme: const DividerThemeData(color: dBorder, thickness: 1, space: 0),
    );
  }

  // ── Custom text styles ──
  /// The ParkinToday wordmark. Heaviest weight in the app, used nowhere else.
  static TextStyle brand(double size, {Color color = text1}) =>
      AppType.sans(fontSize: size, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.4);

  // ── Decoration helpers ──
  static BoxDecoration cardDecoration({double radius = 20, Color? color, bool hasBorder = true}) => BoxDecoration(
    color: color ?? card,
    borderRadius: BorderRadius.circular(radius),
    border: hasBorder ? Border.all(color: border, width: 1.5) : null,
    boxShadow: [
      BoxShadow(color: const Color(0xFF0F1720).withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4)),
    ],
  );

  static BoxDecoration accentGlowDecoration({double radius = 20}) => BoxDecoration(
    gradient: const LinearGradient(
      colors: [darkBg, Color(0xFF1E293B)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(radius),
    boxShadow: [
      BoxShadow(color: accent.withOpacity(0.12), blurRadius: 20, offset: const Offset(0, 6)),
    ],
  );
}
