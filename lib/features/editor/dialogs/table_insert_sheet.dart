import 'package:flutter/material.dart';

import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';

typedef TableSize = ({int rows, int columns});

/// Touch-first table size picker used by the mobile Insert tab. It avoids the
/// tiny 8×8 hover grid that only works well with a mouse.
Future<TableSize?> showTableInsertSheet(BuildContext context) {
  return showModalBottomSheet<TableSize>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => const _TableInsertSheet(),
  );
}

class _TableInsertSheet extends StatefulWidget {
  const _TableInsertSheet();

  @override
  State<_TableInsertSheet> createState() => _TableInsertSheetState();
}

class _TableInsertSheetState extends State<_TableInsertSheet> {
  int _rows = 3;
  int _columns = 3;

  void _setRows(int value) => setState(() => _rows = value.clamp(1, 20));

  void _setColumns(int value) => setState(() => _columns = value.clamp(1, 12));

  @override
  Widget build(BuildContext context) {
    final height = mobileSheetHeight(context, fraction: 0.62);
    return SizedBox(
      height: height,
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _stepperRow(
                      label: 'Rows',
                      value: _rows,
                      min: 1,
                      max: 20,
                      onChanged: _setRows,
                    ),
                    const SizedBox(height: 12),
                    _stepperRow(
                      label: 'Columns',
                      value: _columns,
                      min: 1,
                      max: 12,
                      onChanged: _setColumns,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Preview',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _preview(),
                    const SizedBox(height: 14),
                    const Text(
                      'Quick sizes',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final size in const [
                          (2, 2),
                          (3, 3),
                          (4, 3),
                          (5, 4),
                          (6, 5),
                        ])
                          OutlinedButton(
                            onPressed: () {
                              _setRows(size.$1);
                              _setColumns(size.$2);
                            },
                            child: Text('${size.$1} × ${size.$2}'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$_rows rows × $_columns columns',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context)
                            .pop<TableSize>((rows: _rows, columns: _columns)),
                    icon: const Icon(Icons.grid_on, size: 18),
                    label: const Text('Insert table'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const Icon(Icons.grid_on, color: AppColors.accent, size: 20),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Insert table',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _stepperRow({
    required String label,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Fewer $label'.toLowerCase(),
          onPressed: value <= min ? null : () => onChanged(value - 1),
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 54,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'More $label'.toLowerCase(),
          onPressed: value >= max ? null : () => onChanged(value + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  Widget _preview() {
    const previewRows = 4;
    final columns = _columns;
    final cellWidth = columns > 8 ? 30.0 : 38.0;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: cellWidth * columns,
          child: Column(
            children: List.generate(previewRows, (row) {
              final isLastRow = row == previewRows - 1;
              return Row(
                children: List.generate(columns, (column) {
                  final isLastColumn = column == columns - 1;
                  return Container(
                    width: cellWidth,
                    height: 28,
                    decoration: BoxDecoration(
                      color: row == 0
                          ? const Color(0xFF4472C4)
                          : (row.isOdd
                                ? const Color(0xFFD9E2F3)
                                : Colors.white),
                      border: Border(
                        right: isLastColumn
                            ? BorderSide.none
                            : BorderSide(
                                color: const Color(0xFF8EA9DB),
                                width: 0.7,
                              ),
                        bottom: isLastRow
                            ? BorderSide.none
                            : BorderSide(
                                color: const Color(0xFF8EA9DB),
                                width: 0.7,
                              ),
                      ),
                    ),
                  );
                }),
              );
            }),
          ),
        ),
      ),
    );
  }
}
