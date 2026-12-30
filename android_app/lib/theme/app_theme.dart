import 'package:material_ui/material_ui.dart';

class SvrColors {
  // Brand core (honoring SVR SmartFill AI V5 deep navy + electric lime identity)
  static const Color navy = Color(0xFF0E172B);
  static const Color navyMid = Color(0xFF172542);
  static const Color navySoft = Color(0xFF22345A);
  static const Color lime = Color(0xFFB8F36A);
  static const Color limeDeep = Color(0xFF8CD92F);
  static const Color cobalt = Color(0xFF2563EB);
  static const Color sky = Color(0xFF38BDF8);

  // Semantic accents
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color violet = Color(0xFF7C3AED);

  // Light surfaces
  static const Color lightBg = Color(0xFFF4F6FB);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE5EAF3);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightMuted = Color(0xFF64748B);

  // Dark surfaces
  static const Color darkBg = Color(0xFF090F1D);
  static const Color darkCard = Color(0xFF111B30);
  static const Color darkCardAlt = Color(0xFF17233D);
  static const Color darkBorder = Color(0xFF233252);
  static const Color darkText = Color(0xFFF1F5F9);
  static const Color darkMuted = Color(0xFF94A3B8);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: SvrColors.navy,
      brightness: Brightness.light,
      primary: SvrColors.navy,
      onPrimary: Colors.white,
      secondary: SvrColors.cobalt,
      onSecondary: Colors.white,
      tertiary: SvrColors.lime,
      onTertiary: SvrColors.navy,
      surface: SvrColors.lightCard,
      onSurface: SvrColors.lightText,
      error: SvrColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: SvrColors.lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: SvrColors.lightBg,
        foregroundColor: SvrColors.lightText,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: SvrColors.lightText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: SvrColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SvrColors.lightBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SvrColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SvrColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SvrColors.cobalt, width: 1.6),
        ),
        labelStyle: const TextStyle(color: SvrColors.lightMuted, fontSize: 13),
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SvrColors.navy,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SvrColors.navy,
          side: const BorderSide(color: SvrColors.lightBorder, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: SvrColors.navy,
        side: const BorderSide(color: SvrColors.lightBorder),
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(color: SvrColors.lightBorder, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SvrColors.lightCard,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SvrColors.navy,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: SvrColors.lime,
      brightness: Brightness.dark,
      primary: SvrColors.lime,
      onPrimary: SvrColors.navy,
      secondary: SvrColors.sky,
      onSecondary: SvrColors.navy,
      tertiary: SvrColors.cobalt,
      onTertiary: Colors.white,
      surface: SvrColors.darkCard,
      onSurface: SvrColors.darkText,
      error: SvrColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: SvrColors.darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: SvrColors.darkBg,
        foregroundColor: SvrColors.darkText,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: SvrColors.darkText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: SvrColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SvrColors.darkBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SvrColors.darkCardAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SvrColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SvrColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SvrColors.lime, width: 1.6),
        ),
        labelStyle: const TextStyle(color: SvrColors.darkMuted, fontSize: 13),
        hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SvrColors.lime,
          foregroundColor: SvrColors.navy,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SvrColors.darkText,
          side: const BorderSide(color: SvrColors.darkBorder, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SvrColors.darkCard,
        selectedColor: SvrColors.lime,
        side: const BorderSide(color: SvrColors.darkBorder),
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(color: SvrColors.darkBorder, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SvrColors.darkCard,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SvrColors.lime,
        contentTextStyle: const TextStyle(color: SvrColors.navy, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
  static Color cardBorder(BuildContext context) =>
      isDark(context) ? SvrColors.darkBorder : SvrColors.lightBorder;
  static Color muted(BuildContext context) =>
      isDark(context) ? SvrColors.darkMuted : SvrColors.lightMuted;
  static Color cardAlt(BuildContext context) =>
      isDark(context) ? SvrColors.darkCardAlt : const Color(0xFFF6F9FF);
}
