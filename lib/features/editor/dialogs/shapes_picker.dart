import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ShapesPicker extends StatefulWidget {
  final ValueChanged<String> onShapeSelected;

  const ShapesPicker({super.key, required this.onShapeSelected});

  @override
  State<ShapesPicker> createState() => _ShapesPickerState();
}

class _ShapesPickerState extends State<ShapesPicker> {
  String _searchQuery = '';
  String _activeChip = 'All';

  final List<String> _chips = [
    'All',
    'Lines',
    'Rectangles',
    'Basic Shapes',
    'Arrows',
    'Callouts',
    'Stars',
  ];

  final List<Map<String, dynamic>> _shapes = [
    {'name': 'Rectangle', 'category': 'Rectangles', 'icon': Icons.crop_square},
    {
      'name': 'Rounded Rectangle',
      'category': 'Rectangles',
      'icon': Icons.rounded_corner,
    },
    {'name': 'Oval', 'category': 'Basic Shapes', 'icon': Icons.circle_outlined},
    {
      'name': 'Triangle',
      'category': 'Basic Shapes',
      'icon': Icons.change_history,
    },
    {'name': 'Diamond', 'category': 'Basic Shapes', 'icon': Icons.crop_rotate},
    {'name': 'Line', 'category': 'Lines', 'icon': Icons.horizontal_rule},
    {'name': 'Arrow Line', 'category': 'Lines', 'icon': Icons.arrow_right_alt},
    {'name': 'Right Arrow', 'category': 'Arrows', 'icon': Icons.east},
    {'name': 'Left Arrow', 'category': 'Arrows', 'icon': Icons.west},
    {'name': 'Up Arrow', 'category': 'Arrows', 'icon': Icons.north},
    {'name': 'Down Arrow', 'category': 'Arrows', 'icon': Icons.south},
    {
      'name': 'Speech Bubble',
      'category': 'Callouts',
      'icon': Icons.chat_bubble_outline,
    },
    {'name': 'Star 5-Point', 'category': 'Stars', 'icon': Icons.star_border},
    {
      'name': 'Heart',
      'category': 'Basic Shapes',
      'icon': Icons.favorite_border,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _shapes.where((s) {
      final matchesQuery = s['name'].toString().toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      final matchesChip = _activeChip == 'All' || s['category'] == _activeChip;
      return matchesQuery && matchesChip;
    }).toList();

    return Container(
      width: 320,
      height: 380,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search box
          SizedBox(
            height: 30,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search shapes...',
                prefixIcon: const Icon(Icons.search, size: 16),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 0,
                ),
                isDense: true,
                filled: true,
                fillColor: AppColors.surfaceMuted,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _chips.map((chip) {
                final isSelected = _activeChip == chip;
                return Padding(
                  padding: const EdgeInsets.only(right: 4.0),
                  child: ChoiceChip(
                    label: Text(
                      chip,
                      style: TextStyle(
                        fontSize: 10,
                        color: isSelected
                            ? AppColors.accent
                            : AppColors.textSecondary,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.accentTint,
                    backgroundColor: AppColors.surfaceMuted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 0,
                    ),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _activeChip = chip),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Shape items grid
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1.0,
              ),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final item = filtered[index];
                return Tooltip(
                  message: item['name'] as String,
                  child: InkWell(
                    onTap: () {
                      widget.onShapeSelected(item['name'] as String);
                      Navigator.of(context).pop();
                    },
                    borderRadius: BorderRadius.circular(3),
                    hoverColor: AppColors.surfaceAlt,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        size: 22,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
