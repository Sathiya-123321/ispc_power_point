import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static final ColorScheme _colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.light,
    primary: AppColors.accent,
    onPrimary: Colors.white,
    primaryContainer: AppColors.accentTint,
    onPrimaryContainer: AppColors.accentPressed,
    secondary: AppColors.textSecondary,
    onSecondary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
    error: const Color(0xFFC42B1C),
    onError: Colors.white,
  );

  static final ButtonStyle _textButtonStyle = TextButton.styleFrom(
    foregroundColor: AppColors.accent,
    disabledForegroundColor: AppColors.disabled,
    textStyle: const TextStyle(
      fontFamily: AppTextStyles.interfaceFontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    minimumSize: const Size(52, 30),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    overlayColor: AppColors.accentTint,
  );

  static final ButtonStyle _filledButtonStyle = FilledButton.styleFrom(
    backgroundColor: AppColors.accent,
    foregroundColor: Colors.white,
    disabledBackgroundColor: AppColors.surfaceAlt,
    disabledForegroundColor: AppColors.disabled,
    textStyle: const TextStyle(
      fontFamily: AppTextStyles.interfaceFontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
    minimumSize: const Size(64, 32),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  );

  static final ButtonStyle _outlinedButtonStyle = OutlinedButton.styleFrom(
    foregroundColor: AppColors.text,
    disabledForegroundColor: AppColors.disabled,
    textStyle: const TextStyle(
      fontFamily: AppTextStyles.interfaceFontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    ),
    side: const BorderSide(color: AppColors.borderStrong),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    minimumSize: const Size(64, 32),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    overlayColor: AppColors.surfaceAlt,
  );

  static ThemeData get lightTheme {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.interfaceFontFamily,
      fontFamilyFallback: const [
        'Segoe UI Variable Text',
        'Microsoft YaHei UI',
      ],
      colorScheme: _colorScheme,
      scaffoldBackgroundColor: AppColors.surfaceAlt,
      canvasColor: AppColors.surface,
      primaryColor: AppColors.accent,
      dividerColor: AppColors.border,
      disabledColor: AppColors.disabled,
      hintColor: AppColors.textTertiary,
      shadowColor: const Color(0x33000000),
      splashFactory: InkRipple.splashFactory,
    );

    final TextTheme textTheme = base.textTheme
        .apply(
          fontFamily: AppTextStyles.interfaceFontFamily,
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
        )
        .copyWith(
          bodyLarge: AppTextStyles.body,
          bodyMedium: AppTextStyles.body,
          bodySmall: AppTextStyles.caption,
          labelLarge: const TextStyle(
            fontFamily: AppTextStyles.interfaceFontFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
          labelMedium: AppTextStyles.label,
          labelSmall: AppTextStyles.caption,
          titleMedium: AppTextStyles.paneTitle,
          titleLarge: AppTextStyles.title,
        );

    return base.copyWith(
      textTheme: textTheme,
      iconTheme: const IconThemeData(size: 18, color: AppColors.textSecondary),
      primaryIconTheme: const IconThemeData(color: AppColors.text),
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 16,
        shadowColor: const Color(0x33000000),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
        titleTextStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 13,
          height: 1.35,
          color: AppColors.text,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: const Color(0x26000000),
        textStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 12.5,
          color: AppColors.text,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 500),
        decoration: BoxDecoration(
          color: Color(0xFF323130),
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
        textStyle: TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 11,
          height: 1.2,
          color: Colors.white,
        ),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        hintStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 12,
          color: AppColors.textTertiary,
        ),
        labelStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 11.5,
          color: AppColors.accent,
        ),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFC42B1C)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: _textButtonStyle),
      filledButtonTheme: FilledButtonThemeData(style: _filledButtonStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _filledButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _outlinedButtonStyle),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(
            AppColors.textSecondary,
          ),
          overlayColor: const WidgetStatePropertyAll(AppColors.surfaceAlt),
          iconSize: const WidgetStatePropertyAll(18),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        textColor: AppColors.text,
        iconColor: AppColors.textSecondary,
        selectedColor: AppColors.accent,
        selectedTileColor: AppColors.accentTint,
        contentPadding: EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        side: const BorderSide(color: AppColors.textSecondary, width: 1.2),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.accent;
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.accent;
          return AppColors.borderStrong;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        trackHeight: 2,
        activeTrackColor: AppColors.textSecondary,
        inactiveTrackColor: AppColors.borderStrong,
        thumbColor: AppColors.textSecondary,
        overlayColor: AppColors.surfaceAlt,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.border,
        circularTrackColor: AppColors.border,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF323130),
        contentTextStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 12.5,
          color: Colors.white,
        ),
        actionTextColor: const Color(0xFFF6C7B8),
        behavior: SnackBarBehavior.floating,
        elevation: 6,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(3),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.textTertiary;
          }
          return AppColors.borderStrong;
        }),
        trackColor: const WidgetStatePropertyAll(Colors.transparent),
        trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: Color(0x33C43E1C),
        selectionHandleColor: AppColors.accent,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        textStyle: const TextStyle(
          fontFamily: AppTextStyles.interfaceFontFamily,
          fontSize: 12.5,
          color: AppColors.text,
        ),
      ),
    );
  }
}
