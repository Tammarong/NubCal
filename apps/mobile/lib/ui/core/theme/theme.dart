import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/dashed.dart';

// Sky: the blue backdrop behind headings and full-screen choices.
const skyTop = Color(0xFF047ADB);
const skyMid = Color(0xFF62A9E3);
const skyEnd = Color(0xFF8DBEE7);
const skyText = Color(0xFFDDF0FF);
const skyGlass = Color(0x40FFFFFF);

/// Behind a heading, where a white sheet covers the lower part.
const skyGradient = LinearGradient(
  colors: [skyTop, skyTop, skyMid],
  stops: [0, .18, 1],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);

/// Behind a whole screen.
const fullSkyGradient = LinearGradient(
  colors: [skyTop, skyTop, skyEnd],
  stops: [0, .18, .88],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);

// Highlights.
const mint = Color(0xFF80FDD8);
const glow = Color(0xFF71D6FF);
const aqua = Color(0xFFBCE7FD);
const accent = Color(0xFF1267B0);

// Surfaces and text.
const ink = Color(0xFF131313);
const slate = Color(0xFF66737E);
const fog = Color(0xFFF2F3F6);
const hairline = Color(0xFFDDE5EB);
const leaf = Color(0xFF0A7A56);
const softLeaf = Color(0xFFD3F3E7);

/// Bar colors, in order.
const rainbow = [
  Color(0xFFFD6A60),
  Color(0xFFFFBE79),
  Color(0xFFFFDE62),
  Color(0xFF0FB880),
  Color(0xFF8DBDE9),
];

const sans = 'RethinkSans';
const serif = 'PTSerif';

/// Sentences and choices are set in the serif; labels and numbers are not.
const serifText = TextStyle(fontFamily: serif, height: 1.35);

const lightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);
const darkStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData nubCalTheme() {
  const button = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: const BorderSide(color: hairline),
  );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: sans,
    colorScheme: ColorScheme.fromSeed(seedColor: skyTop).copyWith(
      primary: accent,
      primaryContainer: aqua,
      onPrimaryContainer: ink,
      onSurface: ink,
      onSurfaceVariant: slate,
      surface: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
    ),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      centerTitle: true,
      scrolledUnderElevation: 0,
      systemOverlayStyle: darkStatusBar,
      titleTextStyle: TextStyle(
        fontFamily: sans,
        color: ink,
        fontSize: 19,
        fontWeight: FontWeight.w500,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(32)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentTextStyle: button.copyWith(color: Colors.white, fontSize: 15),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: field,
      enabledBorder: field,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        backgroundColor: ink,
        foregroundColor: Colors.white,
        textStyle: button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        foregroundColor: ink,
        side: const BorderSide(color: ink, width: 1.2),
        shape: const DashedStadiumBorder(),
        textStyle: const TextStyle(fontFamily: serif, fontSize: 17),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: ink, textStyle: button),
    ),
    dividerColor: hairline,
  );
  final text = base.textTheme;
  // Material spaces small text out; this design keeps it tight.
  TextStyle? tight(TextStyle? style) => style?.copyWith(letterSpacing: 0);
  return base.copyWith(
    textTheme: text
        .copyWith(
          bodyLarge: tight(text.bodyLarge),
          bodyMedium: tight(text.bodyMedium)?.copyWith(fontSize: 15),
          bodySmall: tight(text.bodySmall)?.copyWith(fontSize: 13),
          labelLarge: tight(text.labelLarge),
          headlineLarge: const TextStyle(
            fontFamily: sans,
            fontSize: 52,
            fontWeight: FontWeight.w600,
            letterSpacing: -.5,
            height: 1.1,
          ),
          headlineMedium: const TextStyle(
            fontFamily: sans,
            fontSize: 32,
            fontWeight: FontWeight.w500,
            letterSpacing: -.3,
            height: 1.15,
          ),
          titleLarge: const TextStyle(
            fontFamily: sans,
            fontSize: 19,
            fontWeight: FontWeight.w500,
            height: 1.3,
          ),
          titleMedium: const TextStyle(
            fontFamily: serif,
            fontSize: 18,
            fontWeight: FontWeight.w400,
            height: 1.3,
          ),
        )
        .apply(bodyColor: ink, displayColor: ink),
  );
}
