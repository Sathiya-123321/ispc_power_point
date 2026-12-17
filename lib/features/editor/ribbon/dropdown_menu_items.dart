import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class DropdownMenuSection extends StatelessWidget {
  final String title;

  const DropdownMenuSection({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceMuted,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class DropdownMenuItemRow extends StatefulWidget {
  final Widget? icon;
  final String label;
  final String? shortcut;
  final bool isEnabled;
  final bool isChecked;
  final bool hasSubmenu;
  final VoidCallback? onTap;

  const DropdownMenuItemRow({
    super.key,
    this.icon,
    required this.label,
    this.shortcut,
    this.isEnabled = true,
    this.isChecked = false,
    this.hasSubmenu = false,
    this.onTap,
  });

  @override
  State<DropdownMenuItemRow> createState() => _DropdownMenuItemRowState();
}

class _DropdownMenuItemRowState extends State<DropdownMenuItemRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.isEnabled;
    final Color textColor = enabled ? AppColors.text : AppColors.disabled;
    final Color bgColor = (_isHovered && enabled)
        ? AppColors.surfaceAlt
        : Colors.transparent;

    return MouseRegion(
      onEnter: enabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: enabled ? (_) => setState(() => _isHovered = false) : null,
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          color: bgColor,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            children: [
              SizedBox(
                width: 22,
                height: 20,
                child: Center(
                  child: widget.isChecked
                      ? const Icon(
                          Icons.check,
                          size: 14,
                          color: AppColors.accent,
                        )
                      : (widget.icon ?? const SizedBox()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12,
                    color: textColor,
                  ),
                ),
              ),
              if (widget.shortcut != null)
                Text(
                  widget.shortcut!,
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: enabled
                        ? AppColors.textTertiary
                        : AppColors.disabled,
                  ),
                ),
              if (widget.hasSubmenu)
                Icon(Icons.chevron_right, size: 16, color: textColor),
            ],
          ),
        ),
      ),
    );
  }
}
