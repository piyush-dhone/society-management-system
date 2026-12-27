import 'package:flutter/material.dart';

/// ALL colours of the app live here. Change a value once and the whole app follows.
/// (Values were picked from the Figma screenshot - replace them with exact hex codes.)
class AppColors {
  static const primary = Color(0xFF5E5EA8); // main screen / login background
  static const lilac = Color(0xFF8484C2); // side menu (drawer) background
  static const pink = Color(0xFFE94E9B); // icons, buttons, accents
  static const ink = Color(0xFF1E1E4A); // dark text and top-bar icons
  static const hint = Color(0xFF6B6B8F); // grey-purple secondary text
  static const card = Color(0xFFF5F4FC); // light panels and cards

  /// Colour of the menu icon, profile icon and titles in the top bar.
  /// The Figma design uses dark icons. Change to Colors.white if you prefer white.
  static const appBarContent = ink;
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.pink,
    onSecondary: Colors.white,
    surface: AppColors.card,
    onSurface: AppColors.ink,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.primary,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.appBarContent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: AppColors.appBarContent),
      actionsIconTheme: IconThemeData(color: AppColors.appBarContent),
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: AppColors.lilac),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    popupMenuTheme: const PopupMenuThemeData(color: Colors.white),
    timePickerTheme: const TimePickerThemeData(backgroundColor: Colors.white),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: AppColors.pink),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.pink,
      foregroundColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.pink,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
