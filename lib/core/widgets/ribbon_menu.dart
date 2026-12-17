import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Shows a Microsoft 365-style popup menu anchored to the bottom-left of
/// [anchor]. Used by compact ribbon buttons whose secondary commands live in
/// a dropdown, mirroring how PowerPoint collapses galleries at narrow widths.
Future<T?> showRibbonMenu<T>({
  required BuildContext anchor,
  required List<PopupMenuEntry<T>> items,
}) {
  final renderBox = anchor.findRenderObject() as RenderBox?;
  final overlay = Overlay.of(anchor).context.findRenderObject() as RenderBox?;
  if (renderBox == null || overlay == null) return Future<T?>.value();

  final topLeft = renderBox.localToGlobal(Offset.zero, ancestor: overlay);
  final position = RelativeRect.fromLTRB(
    topLeft.dx,
    topLeft.dy + renderBox.size.height,
    overlay.size.width - topLeft.dx - renderBox.size.width,
    0,
  );

  return showMenu<T>(
    context: anchor,
    position: position,
    items: items,
    color: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    elevation: 10,
  );
}

/// Builds a compact popup item with an icon, label and optional check mark.
PopupMenuItem<T> ribbonMenuItem<T>({
  required T value,
  required String label,
  IconData? icon,
  bool checked = false,
}) {
  return PopupMenuItem<T>(
    value: value,
    height: 32,
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
        ] else if (checked) ...[
          const Icon(Icons.check, size: 16, color: AppColors.accent),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontSize: 12.5),
          ),
        ),
      ],
    ),
  );
}
