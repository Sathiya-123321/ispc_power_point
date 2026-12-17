import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class RibbonLargeButton extends StatefulWidget {
  final String label;
  final String? svgPath;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// Optional separate action for the dropdown chevron. The callback receives
  /// the chevron's build context so the menu can be anchored to the button.
  /// When omitted the chevron remains part of the main button hit area.
  final void Function(BuildContext context)? onDropdownPressed;
  final bool hasDropdown;
  final bool isToggled;
  final bool isEnabled;
  final bool lightStyle;

  /// Button width. Some labels (e.g. "Background") need a little more room
  /// than the standard tile; callers can widen only those buttons instead of
  /// scaling the whole ribbon.
  final double width;

  const RibbonLargeButton({
    super.key,
    required this.label,
    this.svgPath,
    this.icon,
    this.onPressed,
    this.onDropdownPressed,
    this.hasDropdown = false,
    this.isToggled = false,
    this.isEnabled = true,
    this.lightStyle = false,
    this.width = 58,
  });

  @override
  State<RibbonLargeButton> createState() => _RibbonLargeButtonState();
}

class _RibbonLargeButtonState extends State<RibbonLargeButton> {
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
    const double iconSize = 30;

    Widget iconWidget;
    if (widget.svgPath != null) {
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
        child: Icon(Icons.crop_original, size: iconSize, color: contentColor),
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
          width: widget.width,
          padding: const EdgeInsets.symmetric(horizontal: 2.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: bgColor,
            border: border,
            borderRadius: BorderRadius.circular(4.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconWidget,
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.ribbonButton.copyWith(
                        color: contentColor,
                      ),
                    ),
                  ),
                  if (widget.hasDropdown) ...[
                    const SizedBox(width: 1),
                    Builder(
                      builder: (chevronContext) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: enabled
                            ? (widget.onDropdownPressed != null
                                  ? () => widget.onDropdownPressed!(
                                      chevronContext,
                                    )
                                  : widget.onPressed)
                            : null,
                        child: MouseRegion(
                          cursor: enabled
                              ? SystemMouseCursors.click
                              : SystemMouseCursors.basic,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 13,
                              color: contentColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
