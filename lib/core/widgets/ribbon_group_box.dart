import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class RibbonGroupBox extends StatelessWidget {
  final String title;
  final Widget child;
  final double? width;
  final double height;

  const RibbonGroupBox({
    super.key,
    required this.title,
    required this.child,
    this.width,
    this.height = 128.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 2.0, vertical: 2.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF9FBFE),
            AppColors.groupBoxFill,
          ],
        ),
        border: Border.all(color: AppColors.groupBoxBorder, width: 1.0),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
                child: Center(child: child),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 8.0),
              decoration: const BoxDecoration(
                color: AppColors.groupLabelStrip,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(3.0)),
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.groupName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
