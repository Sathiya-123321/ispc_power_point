import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class TableGridPicker extends StatefulWidget {
  final void Function(int rows, int cols) onSelect;

  const TableGridPicker({super.key, required this.onSelect});

  @override
  State<TableGridPicker> createState() => _TableGridPickerState();
}

class _TableGridPickerState extends State<TableGridPicker> {
  int _hoverRows = 0;
  int _hoverCols = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _hoverRows > 0 && _hoverCols > 0
                ? '$_hoverCols x $_hoverRows Table'
                : 'Insert Table',
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          for (int r = 1; r <= 8; r++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int c = 1; c <= 8; c++)
                  MouseRegion(
                    onEnter: (_) => setState(() {
                      _hoverRows = r;
                      _hoverCols = c;
                    }),
                    child: GestureDetector(
                      onTap: () {
                        widget.onSelect(r, c);
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          color: (r <= _hoverRows && c <= _hoverCols)
                              ? AppColors.accentTint
                              : AppColors.surfaceMuted,
                          border: Border.all(
                            color: (r <= _hoverRows && c <= _hoverCols)
                                ? AppColors.accent
                                : AppColors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
