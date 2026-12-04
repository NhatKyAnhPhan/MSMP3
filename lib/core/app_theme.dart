import 'package:flutter/material.dart';

const Color kBg = Color(0xFF080A10);
const Color kSurface = Color(0xFF121623);
const Color kSurfaceAlt = Color(0xFF1B2030);
const Color kAccent = Color(0xFF8B5CF6);
const Color kAccentPink = Color(0xFFEC4899);
const Color kTextMuted = Color(0xFF9CA3AF);

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: kAccent,
      brightness: Brightness.dark,
      surface: kBg,
      primary: kAccent,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: kBg,
      fontFamily: 'Segoe UI',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: kSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kSurfaceAlt,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kAccent, width: 1.5),
        ),
        hintStyle: const TextStyle(color: kTextMuted, fontSize: 14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: kSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: kAccent.withValues(alpha: 0.22),
        height: 68,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, color: Colors.white70),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: kAccent);
          }
          return const IconThemeData(color: kTextMuted);
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x1FFFFFFF),
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: kSurfaceAlt,
        selectedColor: kAccent.withValues(alpha: 0.25),
        side: BorderSide.none,
        labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: kSurface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: kSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: kAccent,
        inactiveTrackColor: kAccent.withValues(alpha: 0.18),
        thumbColor: Colors.white,
        overlayColor: kAccent.withValues(alpha: 0.2),
        trackHeight: 4,
      ),
      iconTheme: const IconThemeData(color: kTextMuted),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.white, fontSize: 14),
        bodySmall: TextStyle(color: kTextMuted, fontSize: 12),
        titleMedium: TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(
            color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
      ),
    );
  }

  /// Gradient dùng cho ảnh bìa placeholder và nút chính.
  static const LinearGradient accentGradient = LinearGradient(
    colors: [kAccent, kAccentPink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
