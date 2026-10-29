import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.interfaceFontFamily,
      scaffoldBackgroundColor: AppColors.activeTab,
      primaryColor: AppColors.mainButton,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.tabBorder,
        primary: AppColors.mainButton,
        surface: AppColors.activeTab,
        onSurface: AppColors.text,
      ),
      textTheme: const TextTheme(
        bodyMedium: AppTextStyles.body,
        labelMedium: AppTextStyles.label,
        labelSmall: AppTextStyles.groupName,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.tabRow,
        foregroundColor: AppColors.text,
        elevation: 0,
      ),
    );
  }
}
