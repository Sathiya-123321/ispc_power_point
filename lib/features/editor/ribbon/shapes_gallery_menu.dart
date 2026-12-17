import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../canvas/shape_painter.dart';
import 'dropdown_menu_items.dart';

class ShapesGalleryMenu extends StatelessWidget {
  final List<String> recentlyUsed;
  final ValueChanged<String> onShapeSelected;

  const ShapesGalleryMenu({
    super.key,
    required this.recentlyUsed,
    required this.onShapeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      height: 440,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: const Text(
              'Shapes Gallery',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: [
                if (recentlyUsed.isNotEmpty) ...[
                  const DropdownMenuSection(title: 'Recently Used Shapes'),
                  _buildShapeRow(recentlyUsed, context),
                ],
                const DropdownMenuSection(title: 'Lines'),
                _buildShapeRow(['Line', 'Arrow Line'], context),
                const DropdownMenuSection(title: 'Rectangles'),
                _buildShapeRow(['Rectangle', 'Rounded Rectangle'], context),
                const DropdownMenuSection(title: 'Basic Shapes'),
                _buildShapeRow(['Oval', 'Triangle', 'Diamond'], context),
                const DropdownMenuSection(title: 'Block Arrows'),
                _buildShapeRow(['Right Arrow', 'Left Arrow'], context),
                const DropdownMenuSection(title: 'Stars and Banners'),
                _buildShapeRow(['Star 5-Point'], context),
                const DropdownMenuSection(title: 'Callouts'),
                _buildShapeRow(['Speech Bubble'], context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShapeRow(List<String> shapes, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: shapes.map((shape) {
          return InkWell(
            onTap: () {
              Navigator.pop(context);
              onShapeSelected(shape);
            },
            borderRadius: BorderRadius.circular(2),
            child: Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(3),
                color: AppColors.surface,
              ),
              child: ShapePainterWidget(
                shapeType: shape,
                color: const Color(0xFF4472C4).withValues(alpha: 0.3),
                borderColor: const Color(0xFF2E5B9A),
                borderWidth: 1.2,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
