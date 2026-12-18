import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Constantes de l'application : destinée à la ville de Ngaoundéré (3e commune).
class AppConst {
  static const appName = 'Urbanet';
  static const city = 'Ngaoundéré';
  static const commune = 'Ngaoundéré 3e';
  static const slogan = 'Signalez, suivez, améliorez votre ville.';
}

/// Palette inspirée des couleurs du Cameroun (vert, jaune, rouge), sobre.
class C {
  static const green = Color(0xFF0B6B3A);
  static const deepGreen = Color(0xFF0B4F2C);
  static const yellow = Color(0xFFF5B800);
  static const red = Color(0xFFD92D20);
  static const darkRed = Color(0xFF7A1810);
  static const ink = Color(0xFF0E1726);
  static const muted = Color(0xFF5B6577);
  static const bg = Color(0xFFF5F7F4);
  static const line = Color(0xFFE1E5EC);
  static const photo = Color(0xFFD9E1EE);
}

OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.green, primary: C.green, surface: Colors.white),
  );
  const field = Color(0xFFD5DBE6);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: _border(field),
      enabledBorder: _border(field),
      focusedBorder: _border(C.green, 2),
      errorBorder: _border(C.red, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: C.ink,
        side: const BorderSide(color: field),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
