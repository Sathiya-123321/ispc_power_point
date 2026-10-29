import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class RibbonDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final double width;
  final double height;

  const RibbonDropdown({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.width = 110,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.tabBorder, width: 1.0),
        borderRadius: BorderRadius.circular(2.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      alignment: Alignment.center,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isDense: true,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            size: 16,
            color: Color(0xFF555555),
          ),
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 12,
            color: AppColors.text,
          ),
          dropdownColor: Colors.white,
          elevation: 4,
        ),
      ),
    );
  }
}
