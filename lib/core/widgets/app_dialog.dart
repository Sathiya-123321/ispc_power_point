import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget>? actions;
  final double width;
  final VoidCallback? onClose;

  const AppDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.width = 460,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 24.0),
      child: Center(
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4.0),
            border: Border.all(color: AppColors.tabBorder, width: 1.0),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with Title and close X
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                decoration: const BoxDecoration(
                  color: AppColors.activeTab,
                  border: Border(
                    bottom: BorderSide(color: AppColors.tabBorder, width: 1.0),
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(3.0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onClose ?? () => Navigator.of(context).pop(),
                      hoverColor: const Color(0xFFE81123),
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.close, size: 14, color: Color(0xFF555555)),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: DefaultTextStyle(
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 13,
                    color: AppColors.text,
                  ),
                  child: content,
                ),
              ),

              // Actions
              if (actions != null && actions!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF7FAFD),
                    border: Border(
                      top: BorderSide(color: Color(0xFFE1E8F0), width: 1.0),
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(3.0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
