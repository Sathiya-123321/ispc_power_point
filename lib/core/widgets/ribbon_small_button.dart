import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';

class RibbonSmallButton extends StatefulWidget {
  final String label;
  final String? svgPath;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool hasDropdown;
  final bool isToggled;
  final bool isEnabled;

  const RibbonSmallButton({
    super.key,
    required this.label,
    this.svgPath,
    this.icon,
    this.onPressed,
    this.hasDropdown = false,
    this.isToggled = false,
    this.isEnabled = true,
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

    if (!enabled) {
      bgColor = Colors.transparent;
    } else if (active) {
      bgColor = AppColors.selectedFill;
      border = Border.all(color: AppColors.selectedOrange, width: 1.0);
    } else if (_isHovered) {
      bgColor = AppColors.hover;
      border = Border.all(color: AppColors.hoverBorder, width: 1.0);
    }

    final Color contentColor = enabled
        ? AppColors.text
        : const Color(0xFF9E9E9E);

    Widget iconWidget;
    if (widget.svgPath != null) {
      iconWidget = SvgPicture.asset(
        widget.svgPath!,
        width: 20,
        height: 20,
        colorFilter: ColorFilter.mode(contentColor, BlendMode.srcIn),
      );
    } else if (widget.icon != null) {
      iconWidget = Icon(widget.icon, size: 20, color: contentColor);
    } else {
      iconWidget = SizedBox(width: 20, height: 20, child: Icon(Icons.circle, size: 16, color: contentColor));
    }

    return MouseRegion(
      onEnter: enabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: enabled ? (_) => setState(() => _isHovered = false) : null,
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? widget.onPressed : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
          decoration: BoxDecoration(
            color: bgColor,
            border: border,
            borderRadius: BorderRadius.circular(3.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconWidget,
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: contentColor,
                ),
              ),
              if (widget.hasDropdown) ...[
                const SizedBox(width: 2),
                Icon(
                  Icons.arrow_drop_down,
                  size: 14,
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
