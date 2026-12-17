import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class RibbonDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final double width;
  final double height;
  final bool lightStyle;

  const RibbonDropdown({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.width = 110,
    this.height = 24,
    this.lightStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.borderStrong, width: 1.0),
        borderRadius: BorderRadius.circular(4.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 5.0),
      alignment: Alignment.center,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isDense: true,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 14,
            color: AppColors.textSecondary,
          ),
          style: const TextStyle(
            fontFamily: AppTextStyles.interfaceFontFamily,
            fontSize: 11.5,
            color: AppColors.text,
          ),
          dropdownColor: AppColors.surface,
          elevation: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}
