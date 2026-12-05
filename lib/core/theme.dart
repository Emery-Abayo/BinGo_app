import 'package:flutter/material.dart';

class C {
  static const forest = Color(0xFF163F2C);
  static const forest2 = Color(0xFF1F5139);
  static const forest3 = Color(0xFF2A6247);
  static const sun = Color(0xFFF5C833);
  static const sunSoft = Color(0xFFFDF3CF);
  static const plastic = Color(0xFF2F6BE0);
  static const paper = Color(0xFFB47A3C);
  static const glass = Color(0xFF2E9E6E);
  static const bg = Color(0xFFF3F1EA);
  static const ink = Color(0xFF15241C);
  static const ink2 = Color(0xFF5B665F);
  static const ink3 = Color(0xFF8F9891);
  static const line = Color(0xFFE6E4DC);
  static const red = Color(0xFFE4572E);
  static const greenSoft = Color(0xFFE3F3EA);
  static const green = Color(0xFF1F7A4F);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: C.forest, primary: C.forest, secondary: C.sun, surface: Colors.white),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.ink),
  );
}

const h1 = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: C.ink);
const muted = TextStyle(color: C.ink2, fontSize: 14);
const small = TextStyle(color: C.ink2, fontSize: 13);
const bold = TextStyle(fontWeight: FontWeight.w700);
