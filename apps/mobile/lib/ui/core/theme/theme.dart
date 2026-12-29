import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const lilac = Color(0xFF7045BD);
const softLilac = Color(0xFFF0E7FD);
const canvas = Color(0xFFF7F5FA);
const ink = Color(0xFF1D1824);
const plum = Color(0xFF62586D);
const line = Color(0xFFECE5F1);
const leaf = Color(0xFF397A60);
const softLeaf = Color(0xFFE8F5ED);
const nightDock = Color(0xFF242033);
const wellnessIndigo = Color(0xFF342363);
const wellnessBlue = Color(0xFF4658A9);
const wellnessGradient = LinearGradient(
  colors: [wellnessIndigo, Color(0xFF47409D), wellnessBlue],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);
const heroSecondary = Color(0xFFF0E8FF);
const heroGlass = Color(0x26FFFFFF);
const wellnessOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: canvas,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData nubCalTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: lilac).copyWith(
      primary: lilac,
      primaryContainer: softLilac,
      onPrimaryContainer: ink,
      onSurface: ink,
      onSurfaceVariant: plum,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: wellnessIndigo,
      scrolledUnderElevation: 0,
      foregroundColor: Colors.white,
      systemOverlayStyle: wellnessOverlayStyle,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: canvas,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: nightDock,
      indicatorColor: const Color(0xFFDAC7FF),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? nightDock
              : const Color(0xFFE2D9F5),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          color: states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFFE2D9F5),
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
      height: 72,
      elevation: 0,
    ),
    dividerColor: line,
  );
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.7,
          ),
          headlineMedium: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.1,
          ),
          titleLarge: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -.35,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        )
        .apply(bodyColor: ink, displayColor: ink),
  );
}
