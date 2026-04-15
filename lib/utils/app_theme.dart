import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Deep spiritual palette: midnight blue + saffron gold + ivory
  static const Color midnightBlue = Color(0xFF0A0E1A);
  static const Color deepBlue = Color(0xFF111827);
  static const Color cardBlue = Color(0xFF1A2235);
  static const Color borderBlue = Color(0xFF2A3550);
  static const Color saffron = Color(0xFFFF9500);
  static const Color saffronLight = Color(0xFFFFB340);
  static const Color saffronGlow = Color(0x33FF9500);
  static const Color ivory = Color(0xFFF5F0E8);
  static const Color ivoryDim = Color(0xFFB8B0A0);
  static const Color errorRed = Color(0xFFFF453A);
  static const Color successGreen = Color(0xFF34C759);
  static const Color challengePurple = Color(0xFF9B6DFF);
  static const Color challengeTeal = Color(0xFF32D9BE);

  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: midnightBlue,
      colorScheme: const ColorScheme.dark(
        primary: saffron,
        secondary: saffronLight,
        surface: cardBlue,
        error: errorRed,
      ),
      textTheme: GoogleFonts.nunitoSansTextTheme(
        ThemeData.dark().textTheme,
      ).copyWith(
        displayLarge: GoogleFonts.cormorantGaramond(
          color: ivory,
          fontSize: 56,
          fontWeight: FontWeight.w300,
          letterSpacing: -1,
        ),
        displayMedium: GoogleFonts.cormorantGaramond(
          color: ivory,
          fontSize: 42,
          fontWeight: FontWeight.w300,
        ),
        headlineLarge: GoogleFonts.nunitoSans(
          color: ivory,
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: GoogleFonts.nunitoSans(
          color: ivory,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: GoogleFonts.nunitoSans(
          color: ivory,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: GoogleFonts.nunitoSans(
          color: ivory,
          fontSize: 16,
          height: 1.6,
        ),
        bodyMedium: GoogleFonts.nunitoSans(
          color: ivoryDim,
          fontSize: 14,
          height: 1.5,
        ),
        labelLarge: GoogleFonts.nunitoSans(
          color: midnightBlue,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: midnightBlue,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cormorantGaramond(
          color: ivory,
          fontSize: 22,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
        ),
        iconTheme: const IconThemeData(color: ivory),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? saffron : ivoryDim,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? saffronGlow
              : borderBlue,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: saffron,
          foregroundColor: midnightBlue,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.nunitoSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBlue,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderBlue),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderBlue),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: saffron, width: 1.5),
        ),
        labelStyle: const TextStyle(color: ivoryDim),
        hintStyle: const TextStyle(color: ivoryDim),
      ),
    );
  }
}

// Spiritual day greeting
String getDayGreeting() {
  final hour = DateTime.now().hour;
  if (hour >= 4 && hour < 6) return 'Brahma Muhurta 🌄';
  if (hour >= 6 && hour < 12) return 'Suprabhatam 🌅';
  if (hour >= 12 && hour < 17) return 'Good Afternoon ☀️';
  if (hour >= 17 && hour < 21) return 'Sandhya Kaal 🌇';
  return 'Shubha Ratri 🌙';
}
