import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  static Color getPrimaryColor(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return AppColors.teal;
      case UserRole.shopper:
        return AppColors.coral;
      default:
        return AppColors.teal;
    }
  }

  static Color getPrimaryLight(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return AppColors.tealLight;
      case UserRole.shopper:
        return AppColors.coralLight;
      default:
        return AppColors.tealLight;
    }
  }

  static Color getPrimaryDark(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return AppColors.tealDark;
      case UserRole.shopper:
        return AppColors.coralDark;
      default:
        return AppColors.tealDark;
    }
  }

  static ThemeData getTheme(UserRole role, {bool isDark = false}) {
    final primaryColor = getPrimaryColor(role);
    final primaryLight = getPrimaryLight(role);
    final primaryDark = getPrimaryDark(role);
    
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      textTheme: AppTextStyles.textTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: primaryLight,
        surface: isDark ? AppColors.gray900 : AppColors.gray50,
        surfaceContainer: isDark ? AppColors.gray800 : Colors.white,
        error: AppColors.error,
        brightness: isDark ? Brightness.dark : Brightness.light,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        color: isDark ? AppColors.gray800 : Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.gray800 : AppColors.gray100,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        labelStyle: TextStyle(color: isDark ? AppColors.gray400 : AppColors.gray600),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: isDark ? AppColors.gray900 : AppColors.gray50,
        foregroundColor: isDark ? Colors.white : AppColors.gray900,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? AppColors.gray800 : AppColors.gray100,
        selectedColor: primaryColor.withValues(alpha: 0.2),
        labelStyle: TextStyle(color: isDark ? AppColors.gray200 : AppColors.gray700),
        secondaryLabelStyle: TextStyle(color: primaryDark),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );

    return baseTheme;
  }
}
