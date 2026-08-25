import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get dark {
    final textTheme = GoogleFonts.poppinsTextTheme(
      ThemeData.dark(useMaterial3: true).textTheme,
    ).apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.chrome,
      textTheme: textTheme,
      iconTheme: const IconThemeData(size: 18, color: AppColors.muted),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          iconSize: 18,
          foregroundColor: AppColors.muted,
          visualDensity: VisualDensity.compact,
        ),
      ),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        surface: AppColors.chrome,
        error: AppColors.red,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.chrome,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.line, width: 0.4),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.chrome,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.chrome,
        modalBarrierColor: Colors.black54,
        dragHandleColor: AppColors.line,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.chrome,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.line, width: 0.4),
        ),
        textStyle: GoogleFonts.poppins(color: AppColors.text, fontSize: 13),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.chrome,
        surfaceTintColor: Colors.transparent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.chrome,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
          color: AppColors.text,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.chrome,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.muted,
        selectedIconTheme: IconThemeData(size: 18),
        unselectedIconTheme: IconThemeData(size: 17),
        type: BottomNavigationBarType.fixed,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.line, width: 0.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          foregroundColor: AppColors.text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.chrome,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line, width: 0.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line, width: 0.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 0.6),
        ),
      ),
    );
  }
}
