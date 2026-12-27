import 'package:flutter/material.dart';

// Uygulamanın renkleri: nane zemin, çam yeşili ve güneş sarısı.
const Color anaRenk = Color(0xFF1B6F6B); // çam yeşili
const Color ikinciRenk = Color(0xFFFFD25A); // güneş sarısı
const Color zemin = Color(0xFFF2F9F6);
const Color nane = Color(0xFFDFF2EC);
const Color murekkep = Color(0xFF17302E);
const Color soluk = Color(0xFF54696A);
const Color cizgi = Color(0xFFD8E8E3);

const Color yildizRengi = Color(0xFFF2A900);
const Color gelirRengi = Color(0xFF2E7D4F);
const Color giderRengi = Color(0xFFC0392B);

ThemeData uygulamaTemasi() {
  final renkler = ColorScheme.fromSeed(
    seedColor: anaRenk,
    primary: anaRenk,
    onPrimary: Colors.white,
    secondary: ikinciRenk,
    onSecondary: murekkep,
    secondaryContainer: nane,
    onSecondaryContainer: murekkep,
    surface: Colors.white,
    onSurface: murekkep,
    onSurfaceVariant: soluk,
    outline: cizgi,
    outlineVariant: cizgi,
    brightness: Brightness.light,
  );
  final kose = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const dugmeYazisi = TextStyle(
      fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700);

  OutlineInputBorder kutu(Color renk, [double kalinlik = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: renk, width: kalinlik),
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Jakarta',
    colorScheme: renkler,
    scaffoldBackgroundColor: zemin,
    appBarTheme: const AppBarTheme(
      backgroundColor: zemin,
      foregroundColor: murekkep,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontFamily: 'Jakarta',
          color: murekkep,
          fontSize: 20,
          letterSpacing: -0.3,
          fontWeight: FontWeight.w800),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: cizgi),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      prefixIconColor: anaRenk,
      labelStyle: const TextStyle(color: soluk),
      hintStyle: const TextStyle(color: soluk),
      border: kutu(cizgi),
      enabledBorder: kutu(cizgi),
      focusedBorder: kutu(anaRenk, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: kose,
        textStyle: dugmeYazisi,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        backgroundColor: Colors.white,
        foregroundColor: anaRenk,
        side: const BorderSide(color: cizgi),
        shape: kose,
        textStyle: dugmeYazisi,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style:
          TextButton.styleFrom(textStyle: dugmeYazisi.copyWith(fontSize: 14)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: Colors.white,
        selectedBackgroundColor: anaRenk,
        selectedForegroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        textStyle: dugmeYazisi.copyWith(fontSize: 13.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: ikinciRenk,
      showCheckmark: false,
      side: const BorderSide(color: cizgi),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: const TextStyle(
          fontFamily: 'Jakarta',
          color: murekkep,
          fontSize: 13,
          fontWeight: FontWeight.w600),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: ikinciRenk,
      foregroundColor: murekkep,
      elevation: 2,
      extendedTextStyle: dugmeYazisi,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
    dividerTheme: const DividerThemeData(color: cizgi, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: ikinciRenk,
      iconTheme: WidgetStateProperty.resolveWith((d) => IconThemeData(
          color: d.contains(WidgetState.selected) ? murekkep : soluk)),
      labelTextStyle: WidgetStateProperty.resolveWith((d) => TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 11.5,
            color: d.contains(WidgetState.selected) ? murekkep : soluk,
            fontWeight: d.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
          )),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: murekkep,
      contentTextStyle: const TextStyle(
          fontFamily: 'Jakarta',
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
