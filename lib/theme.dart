import 'package:flutter/material.dart';

/// Tema gelap Vosik — ala Spotify.
///
/// Warna merek:
/// - background #121212, permukaan kartu #181818 / #282828
/// - aksen hijau #1DB954, teks putih, teks sekunder #B3B3B3
class VosikTheme {
  VosikTheme._();

  static const Color kBackground = Color(0xFF121212);
  static const Color kSurface = Color(0xFF181818);
  static const Color kCard = Color(0xFF282828);
  static const Color kAccent = Color(0xFF1DB954);
  static const Color kTextPrimary = Colors.white;
  static const Color kTextSecondary = Color(0xFFB3B3B3);

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: kAccent,
      secondary: kAccent,
      surface: kSurface,
      error: Color(0xFFE22134),
      onPrimary: Colors.black,
      onSecondary: Colors.black,
      onSurface: kTextPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: kBackground,
      colorScheme: colorScheme,
      primaryColor: kAccent,
      cardColor: kSurface,
      canvasColor: kBackground,
      dividerColor: Colors.white12,
      appBarTheme: const AppBarTheme(
        backgroundColor: kBackground,
        foregroundColor: kTextPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: kTextPrimary,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF000000),
        selectedItemColor: kAccent,
        unselectedItemColor: kTextSecondary,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: kAccent,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
        thumbColor: Colors.white,
        overlayColor: kAccent.withValues(alpha: 0.2),
        trackHeight: 4,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: kAccent,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: kTextPrimary,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: kTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        titleMedium: TextStyle(
          color: kTextPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: TextStyle(
          color: kTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: kTextPrimary, fontSize: 16),
        bodyMedium: TextStyle(color: kTextPrimary, fontSize: 14),
        bodySmall: TextStyle(color: kTextSecondary, fontSize: 13),
        labelMedium: TextStyle(color: kTextSecondary, fontSize: 12),
      ),
      iconTheme: const IconThemeData(color: kTextPrimary),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: kAccent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kAccent,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
    );
  }

  /// Format durasi detik menjadi "m:ss", misal 219 -> "3:39".
  /// Nilai negatif atau nol menghasilkan "0:00".
  static String formatDuration(int seconds) {
    if (seconds <= 0) return '0:00';
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  /// Format [Duration] menjadi "m:ss".
  static String formatDurationFrom(Duration duration) =>
      formatDuration(duration.inSeconds);
}
