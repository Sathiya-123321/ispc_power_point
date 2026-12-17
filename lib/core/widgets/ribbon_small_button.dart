import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class RibbonSmallButton extends StatefulWidget {
  final String label;
  final String? svgPath;
  final IconData? icon;
  final Widget? customIcon;
  final VoidCallback? onPressed;
  final bool hasDropdown;
  final bool isToggled;
  final bool isEnabled;
  final bool lightStyle;

  const RibbonSmallButton({
    super.key,
    required this.label,
    this.svgPath,
    this.icon,
    this.customIcon,
    this.onPressed,
    this.hasDropdown = false,
    this.isToggled = false,
    this.isEnabled = true,
    this.lightStyle = false,
  });

  @override
  State<RibbonSmallButton> createState() => _RibbonSmallButtonState();
}

class _RibbonSmallButtonState extends State<RibbonSmallButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bool active = widget.isToggled;
    final bool enabled = widget.isEnabled;

    Color bgColor = Colors.transparent;
    Border? border;
    if (enabled) {
      if (active) {
        bgColor = const Color(0xFFEDEBE9);
        border = Border.all(color: AppColors.borderStrong, width: 1.0);
      } else if (_isHovered) {
        bgColor = AppColors.surfaceAlt;
      }
    }

    final Color contentColor = enabled ? AppColors.text : AppColors.disabled;
    const double iconSize = 16;

    Widget iconWidget;
    if (widget.customIcon != null) {
      iconWidget = SizedBox(
        width: iconSize,
        height: iconSize,
        child: Center(child: widget.customIcon),
      );
    } else if (widget.svgPath != null) {
      iconWidget = SvgPicture.asset(
        widget.svgPath!,
        width: iconSize,
        height: iconSize,
        colorFilter: ColorFilter.mode(contentColor, BlendMode.srcIn),
      );
    } else if (widget.icon != null) {
      iconWidget = Icon(widget.icon, size: iconSize, color: contentColor);
    } else {
      iconWidget = SizedBox(
        width: iconSize,
        height: iconSize,
        child: Icon(Icons.circle, size: 12, color: contentColor),
      );
    }

    return MouseRegion(
      onEnter: enabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: enabled ? (_) => setState(() => _isHovered = false) : null,
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
          decoration: BoxDecoration(
            color: bgColor,
            border: border,
            borderRadius: BorderRadius.circular(4.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconWidget,
              if (widget.label.isNotEmpty) ...[
                const SizedBox(width: 5),
                Text(
                  widget.label,
                  maxLines: 1,
                  style: AppTextStyles.ribbonButton.copyWith(
                    color: contentColor,
                  ),
                ),
              ],
              if (widget.hasDropdown) ...[
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 12,
                  color: contentColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
