import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// A Microsoft 365 ribbon group: commands sit directly on the ribbon surface
/// and groups are separated by a single hairline rule with a small label at
/// the bottom. The [lightStyle] flag is retained for API compatibility.
class RibbonGroupBox extends StatelessWidget {
  final String title;
  final Widget child;
  final double? width;
  final double height;
  final VoidCallback? onDialogLauncherPressed;
  final bool lightStyle;

  const RibbonGroupBox({
    super.key,
    required this.title,
    required this.child,
    this.width,
    this.height = 128.0,
    this.onDialogLauncherPressed,
    this.lightStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.border, width: 1.0)),
      ),
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7.0, 2.0, 7.0, 0.0),
                child: Align(alignment: Alignment.centerLeft, child: child),
              ),
            ),
            SizedBox(
              height: 18,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onDialogLauncherPressed != null)
                    Tooltip(
                      message: 'More $title options',
                      child: InkWell(
                        onTap: onDialogLauncherPressed,
                        borderRadius: BorderRadius.circular(3),
                        hoverColor: AppColors.surfaceAlt,
                        child: const Padding(
                          padding: EdgeInsets.fromLTRB(2, 3, 4, 3),
                          child: Icon(
                            Icons.open_in_new,
                            size: 9,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
