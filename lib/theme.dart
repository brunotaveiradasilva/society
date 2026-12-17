import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Roxo chapado no topo, fundo branco sem molduras, números grandes e
/// atalhos redondos em cinza-claro.
const brand = Color(0xFF7A12CC);
const brandSoft = Color(0xFFF2E7FB);
const ink = Color(0xFF1F1B24);
const inkSoft = Color(0xFF69636F);
const tile = Color(0xFFF1F0F4);
const line = Color(0xFFE7E5EB);
const paidGreen = Color(0xFF0B7A48);
const danger = Color(0xFFC9252D);
const dangerSoft = Color(0xFFFCE8E8);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brand).copyWith(
    primary: brand,
    onPrimary: Colors.white,
    primaryContainer: brandSoft,
    onPrimaryContainer: brand,
    secondary: ink,
    onSecondary: Colors.white,
    secondaryContainer: brandSoft,
    onSecondaryContainer: ink,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: inkSoft,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Colors.white,
    surfaceContainerHigh: tile,
    surfaceContainerHighest: line,
    outline: const Color(0xFFBDBDBD),
    outlineVariant: line,
    error: danger,
    errorContainer: dangerSoft,
    onErrorContainer: danger,
  );

  final base = ThemeData(useMaterial3: true).textTheme
      .apply(bodyColor: ink, displayColor: ink);
  // Cada peso é um arquivo de fonte: definir aqui, estilo por estilo, evita
  // negrito artificial do navegador.
  TextStyle font(TextStyle? style, FontWeight weight) => GoogleFonts.figtree(
    textStyle: style,
    fontWeight: weight,
    letterSpacing: 0,
  );
  final text = TextTheme(
    headlineLarge: font(base.headlineLarge, FontWeight.w800),
    headlineMedium: font(base.headlineMedium, FontWeight.w800),
    headlineSmall: font(base.headlineSmall, FontWeight.w800),
    titleLarge: font(base.titleLarge, FontWeight.w800),
    titleMedium: font(base.titleMedium, FontWeight.w700),
    titleSmall: font(base.titleSmall, FontWeight.w700),
    bodyLarge: font(base.bodyLarge, FontWeight.w400),
    bodyMedium: font(base.bodyMedium, FontWeight.w400),
    bodySmall: font(base.bodySmall, FontWeight.w400),
    labelLarge: font(base.labelLarge, FontWeight.w700),
    labelMedium: font(base.labelMedium, FontWeight.w700),
    labelSmall: font(base.labelSmall, FontWeight.w700),
  );

  const pill = StadiumBorder();
  final buttonText = text.labelLarge?.copyWith(fontSize: 15);

  return ThemeData(
    useMaterial3: true,
    fontFamily: text.bodyMedium!.fontFamily,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: AppBarTheme(
      backgroundColor: brand,
      foregroundColor: Colors.white,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 20,
        color: Colors.white,
      ),
      actionsIconTheme: const IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        disabledBackgroundColor: line,
        disabledForegroundColor: inkSoft,
        shape: pill,
        minimumSize: const Size(0, 50),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: tile,
        side: BorderSide.none,
        shape: pill,
        minimumSize: const Size(0, 50),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: brand,
        shape: pill,
        textStyle: buttonText,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: brandSoft,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => text.labelMedium?.copyWith(
          color: s.contains(WidgetState.selected) ? brand : inkSoft,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? brand : inkSoft,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? brand : const Color(0xFFBDB8C4),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: brandSoft,
        selectedForegroundColor: brand,
        foregroundColor: ink,
        side: const BorderSide(color: line),
        textStyle: buttonText,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      shape: const StadiumBorder(),
      labelStyle: text.labelLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tile,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: brand, width: 2),
      ),
      floatingLabelStyle: const TextStyle(color: brand),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: brand,
      selectionColor: brandSoft,
      selectionHandleColor: brand,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
      actionTextColor: const Color(0xFFD9B3F7),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: line,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: line),
  );
}
