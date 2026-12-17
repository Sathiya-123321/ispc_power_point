import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class GalleryStripItem {
  final String id;
  final Widget child;
  final String? tooltip;

  const GalleryStripItem({required this.id, required this.child, this.tooltip});
}

class GalleryStrip extends StatefulWidget {
  final List<GalleryStripItem> items;
  final String? selectedId;
  final ValueChanged<String>? onSelected;
  final VoidCallback? onMorePressed;
  final double width;
  final double height;

  const GalleryStrip({
    super.key,
    required this.items,
    this.selectedId,
    this.onSelected,
    this.onMorePressed,
    this.width = 240,
    this.height = 86,
  });

  @override
  State<GalleryStrip> createState() => _GalleryStripState();
}

class _GalleryStripState extends State<GalleryStrip> {
  final ScrollController _scrollController = ScrollController();

  void _scrollUp() {
    _scrollController.animateTo(
      (_scrollController.offset - 60).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  void _scrollDown() {
    _scrollController.animateTo(
      (_scrollController.offset + 60).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.0),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3.0),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(3.0),
                child: Row(
                  children: widget.items.map((item) {
                    final bool isSelected = item.id == widget.selectedId;
                    return GestureDetector(
                      onTap: () => widget.onSelected?.call(item.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 90),
                        margin: const EdgeInsets.only(right: 4.0),
                        padding: const EdgeInsets.all(2.0),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.accentTint
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.border,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                          borderRadius: BorderRadius.circular(3.0),
                        ),
                        child: item.child,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            Container(
              width: 18,
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.border, width: 1.0),
                ),
                color: AppColors.surfaceMuted,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _scrollUp,
                      child: const Center(
                        child: Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(
                    child: InkWell(
                      onTap: _scrollDown,
                      child: const Center(
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onMorePressed,
                      child: const Center(
                        child: Icon(
                          Icons.more_horiz_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
