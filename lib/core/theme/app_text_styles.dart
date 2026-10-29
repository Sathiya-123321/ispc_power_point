import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static const String interfaceFontFamily = 'Segoe UI';
  static const String slideFontFamily = 'Calibri';

  // Interface Text Styles (Segoe UI)
  static const TextStyle label = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 13,
    color: AppColors.text,
  );

  static const TextStyle groupName = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.groupNameText,
  );

  static const TextStyle body = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 13,
    color: AppColors.text,
  );

  static const TextStyle ribbonTab = TextStyle(
    fontFamily: interfaceFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
  );

  // Slide Text Styles (Calibri)
  static const TextStyle slideTitle = TextStyle(
    fontFamily: slideFontFamily,
    fontSize: 44,
    fontWeight: FontWeight.bold,
    color: AppColors.text,
  );

  static const TextStyle slideSubtitle = TextStyle(
    fontFamily: slideFontFamily,
    fontSize: 24,
    color: AppColors.text,
  );

  static const TextStyle slideBody = TextStyle(
    fontFamily: slideFontFamily,
    fontSize: 18,
    color: AppColors.text,
  );
}
