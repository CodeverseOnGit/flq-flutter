import 'package:flutter/material.dart';

class AppColors {
  static const cream = Color(0xFFFDF8F2);
  static const creamDark = Color(0xFFF5EDE0);
  static const creamDarker = Color(0xFFEDE0CE);
  static const warmOrange = Color(0xFFE8845A);
  static const warmOrangeLight = Color(0xFFF09D7A);
  static const warmOrangeDark = Color(0xFFC96A40);
  static const softBlue = Color(0xFF6B9BB8);
  static const softBlueDark = Color(0xFF4A7A98);
  static const forestGreen = Color(0xFF5A8A6A);
  static const forestGreenDark = Color(0xFF3D6B50);
  static const textPrimary = Color(0xFF2C1810);
  static const textSecondary = Color(0xFF6B4F3F);
  static const textMuted = Color(0xFF9B8070);
  static const white = Color(0xFFFFFFFF);
  static const error = Color(0xFFDC3545);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        fontFamily: 'Georgia',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.warmOrange,
          primary: AppColors.warmOrange,
          secondary: AppColors.softBlue,
          surface: AppColors.cream,
          background: AppColors.cream,
          error: AppColors.error,
        ),
        scaffoldBackgroundColor: AppColors.cream,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        cardTheme: CardThemeData(
          color: AppColors.white,
          elevation: 2,
          shadowColor: AppColors.textPrimary.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.warmOrange,
            foregroundColor: AppColors.white,
            elevation: 2,
            shadowColor: AppColors.warmOrange.withOpacity(0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.warmOrange,
            side: const BorderSide(color: AppColors.warmOrange, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.warmOrange,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: AppColors.creamDarker, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: AppColors.creamDarker, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: AppColors.warmOrange, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.error, width: 2),
          ),
          labelStyle:
              const TextStyle(color: AppColors.textMuted, fontSize: 14),
          hintStyle:
              const TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: AppColors.creamDark,
          labelStyle:
              const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        dividerTheme: const DividerThemeData(
          color: AppColors.creamDarker,
          thickness: 1,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.white,
          selectedItemColor: AppColors.warmOrange,
          unselectedItemColor: AppColors.textMuted,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),
      );
}
