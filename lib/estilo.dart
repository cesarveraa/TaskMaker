import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const lavanda = Color(0xFF7082B5);

/// La de la cabecera: un poco más oscura, para que el texto blanco se lea.
const cabecera = Color(0xFF5E70A6);
const lavandaOscura = Color(0xFF3F4F80);
const panel = Color(0xFF76A0B7);
const verde = Color(0xFF0A7536);
const rojo = Color(0xFFB3231F);
const tinta = Color(0xFF1C2433);
const suave = Color(0xFF56607A);
const linea = Color(0xFFD5DAE8);
const papel = Color(0xFFF7F8FC);

/// Las barras del teléfono: iconos blancos arriba, o oscuros en las pantallas claras.
const barras = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);
final barrasClaras = barras.copyWith(statusBarIconBrightness: Brightness.dark, statusBarBrightness: Brightness.light);

/// Todo va en Dekko, la letra a mano del original. Es menuda: por eso los tamaños son grandes.
ThemeData tema() {
  const borde = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: Color(0xFF8A93AC)),
  );
  TextStyle t(double n, [double alto = 1.25]) => TextStyle(fontSize: n, height: alto, color: tinta);
  const boton = Size(64, 52), pildora = StadiumBorder(), letra = TextStyle(fontFamily: 'Dekko', fontSize: 21);
  // La letra queda alta en su renglón: un poco de aire arriba la centra.
  const aire = EdgeInsets.fromLTRB(22, 5, 22, 0);
  return ThemeData(
    fontFamily: 'Dekko',
    colorScheme: ColorScheme.fromSeed(seedColor: lavanda).copyWith(
      primary: verde,
      onPrimary: Colors.white,
      secondary: lavanda,
      surface: Colors.white,
      onSurface: tinta,
      onSurfaceVariant: suave,
      error: rojo,
      outline: const Color(0xFF8A93AC),
      outlineVariant: linea,
    ),
    scaffoldBackgroundColor: papel,
    textTheme: TextTheme(
      displaySmall: t(42, 1.1),
      headlineMedium: t(32, 1.15),
      headlineSmall: t(27),
      titleLarge: t(25),
      titleMedium: t(22),
      titleSmall: t(19),
      bodyLarge: t(20, 1.35),
      bodyMedium: t(18.5, 1.35),
      bodySmall: t(17),
      labelLarge: t(20),
      labelMedium: t(17),
      labelSmall: t(16),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: lavandaOscura,
      foregroundColor: Colors.white,
      centerTitle: false,
      systemOverlayStyle: barras,
      titleTextStyle: TextStyle(fontFamily: 'Dekko', fontSize: 26, color: Colors.white),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: boton, padding: aire, shape: pildora, textStyle: letra),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: boton, padding: aire, shape: pildora, textStyle: letra),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: letra)),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: verde, foregroundColor: Colors.white),
    inputDecorationTheme: const InputDecorationTheme(filled: true, fillColor: Colors.white, border: borde, enabledBorder: borde, errorMaxLines: 3, helperMaxLines: 3),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontFamily: 'Dekko', fontSize: 19, color: Colors.white),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, showDragHandle: true, constraints: BoxConstraints(maxWidth: 640)),
    chipTheme: const ChipThemeData(
      labelStyle: TextStyle(fontFamily: 'Dekko', fontSize: 18, color: tinta),
      showCheckmark: false,
    ),
  );
}
