import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../canvas/table_widgets.dart';

/// Opens the touch-first table editor used by the mobile editor, the canvas
/// context menu and the Home ribbon. Every change is previewed live and the
/// whole table is committed in a single undo step when the user taps Done.
Future<void> showTableEditorSheet(
  BuildContext context, {
  required int slideIndex,
  required String elementId,
}) async {
  // A canvas cell TextField may still own focus from direct typing. Clear it
  // so the keyboard cannot reappear underneath or after the editor sheet.
  FocusManager.instance.primaryFocus?.unfocus();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) =>
        _TableEditorSheet(slideIndex: slideIndex, elementId: elementId),
  );
  FocusManager.instance.primaryFocus?.unfocus();
}

class _TableEditorSheet extends ConsumerStatefulWidget {
  final int slideIndex;
  final String elementId;

  const _TableEditorSheet({required this.slideIndex, required this.elementId});

  @override
  ConsumerState<_TableEditorSheet> createState() => _TableEditorSheetState();
}

class _TableEditorSheetState extends ConsumerState<_TableEditorSheet> {
  static const _fillPalette = <Color>[
    Color(0xFF4472C4),
    Color(0xFFD9E2F3),
    Color(0xFFED7D31),
    Color(0xFFFBE5D6),
    Color(0xFF2E7D52),
    Color(0xFFE2EFDA),
    Color(0xFFFFC000),
    Color(0xFFFFF2CC),
    Color(0xFF7030A0),
    Color(0xFFEADCF4),
    Color(0xFF605E5C),
    Color(0xFFF3F2F1),
    Colors.white,
  ];

  static const _textPalette = <Color>[
    Color(0xFF201F1E),
    Colors.white,
    Color(0xFFC43E1C),
    Color(0xFF4472C4),
    Color(0xFF2E7D52),
    Color(0xFF7030A0),
    Color(0xFFED7D31),
    Color(0xFF605E5C),
  ];

  final TextEditingController _cellController = TextEditingController();

  late int _rows;
  late int _columns;
  late List<List<String>> _cells;
  late List<List<int>> _fills;
  late List<List<int>> _textColors;
  late List<List<double>> _fontSizes;
  late List<List<String>> _alignments;
  late List<double> _columnWeights;
  late List<double> _rowWeights;
  late String _tableStyle;

  int _selectedRow = 0;
  int _selectedColumn = 0;

  @override
  void initState() {
    super.initState();
    final element = ref
        .read(presentationControllerProvider.notifier)
        .getElement(widget.slideIndex, widget.elementId);
    if (element == null) {
      _rows = 1;
      _columns = 1;
      _cells = [
        [''],
      ];
      _fills = [
        [0],
      ];
      _textColors = [
        [0],
      ];
      _fontSizes = [
        [14],
      ];
      _alignments = [
        ['left'],
      ];
      _columnWeights = [1];
      _rowWeights = [1];
      _tableStyle = 'medium';
      return;
    }
    _rows = tableRows(element);
    _columns = tableColumns(element);
    _cells = _stringGrid(element.cellTexts);
    _fills = _intGrid(element.cellFillColors);
    _textColors = _intGrid(element.cellTextColors);
    _fontSizes = _doubleGrid(element.cellFontSizes);
    _alignments = element.cellAlignments
        .map((row) => row.map((value) => value).toList())
        .toList();
    _columnWeights = normalizedTableWeights(
      element.tableColumnWeights,
      _columns,
    ).toList();
    _rowWeights = normalizedTableWeights(
      element.tableRowWeights,
      _rows,
    ).toList();
    _tableStyle = element.tableStyle;
    _normalizeAll();
    _cellController.text = _cells[0][0];
  }

  List<List<String>> _stringGrid(List<List<String>> source) {
    return List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < source.length && column < source[row].length) {
          return source[row][column];
        }
        return '';
      });
    });
  }

  List<List<int>> _intGrid(List<List<int>> source) {
    return List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < source.length && column < source[row].length) {
          return source[row][column];
        }
        return 0;
      });
    });
  }

  List<List<double>> _doubleGrid(List<List<double>> source) {
    return List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < source.length && column < source[row].length) {
          return source[row][column];
        }
        return 0;
      });
    });
  }

  @override
  void dispose() {
    _cellController.dispose();
    super.dispose();
  }

  void _normalizeAll() {
    _cells = List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < _cells.length && column < _cells[row].length) {
          return _cells[row][column];
        }
        return '';
      });
    });
    _fills = List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < _fills.length && column < _fills[row].length) {
          return _fills[row][column];
        }
        return 0;
      });
    });
    _textColors = List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < _textColors.length && column < _textColors[row].length) {
          return _textColors[row][column];
        }
        return 0;
      });
    });
    _fontSizes = List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < _fontSizes.length && column < _fontSizes[row].length) {
          return _fontSizes[row][column];
        }
        return 0;
      });
    });
    _alignments = List.generate(_rows, (row) {
      return List.generate(_columns, (column) {
        if (row < _alignments.length && column < _alignments[row].length) {
          return _alignments[row][column];
        }
        return '';
      });
    });
    _columnWeights = normalizedTableWeights(_columnWeights, _columns).toList();
    _rowWeights = normalizedTableWeights(_rowWeights, _rows).toList();
    _selectedRow = _selectedRow.clamp(0, math.max(0, _rows - 1));
    _selectedColumn = _selectedColumn.clamp(0, math.max(0, _columns - 1));
  }

  SlideElement? get _currentElement => ref
      .read(presentationControllerProvider.notifier)
      .getElement(widget.slideIndex, widget.elementId);

  double _fontSizeAt(int row, int column) {
    final value = _fontSizes[row][column];
    if (value > 0) return value;
    return 14;
  }

  String _alignmentAt(int row, int column) {
    final value = _alignments[row][column];
    return value.isEmpty ? 'left' : value;
  }

  void _selectCell(int row, int column) {
    setState(() {
      _selectedRow = row;
      _selectedColumn = column;
      _cellController.value = TextEditingValue(
        text: _cells[row][column],
        selection: TextSelection.collapsed(offset: _cells[row][column].length),
      );
    });
  }

  void _setCellText(String value) {
    _cells[_selectedRow][_selectedColumn] = value;
    setState(() {});
  }

  void _setFill(Color? color) {
    setState(() {
      _fills[_selectedRow][_selectedColumn] = color?.toARGB32() ?? 0;
    });
  }

  void _setTextColor(Color? color) {
    setState(() {
      _textColors[_selectedRow][_selectedColumn] = color?.toARGB32() ?? 0;
    });
  }

  void _setFontSize(double size) {
    setState(() {
      _fontSizes[_selectedRow][_selectedColumn] = size.clamp(8.0, 48.0);
    });
  }

  void _setAlignment(TextAlign alignment) {
    setState(() {
      _alignments[_selectedRow][_selectedColumn] = alignment.name;
    });
  }

  void _addRow({required bool below}) {
    if (_rows >= 30) return;
    final at = (_selectedRow + (below ? 1 : 0)).clamp(0, _rows);
    setState(() {
      _rows += 1;
      _cells.insert(at, List<String>.filled(_columns, ''));
      _fills.insert(at, List<int>.filled(_columns, 0));
      _textColors.insert(at, List<int>.filled(_columns, 0));
      _fontSizes.insert(at, List<double>.filled(_columns, 0));
      _alignments.insert(at, List<String>.filled(_columns, ''));
      _rowWeights.insert(at, 1);
      _selectedRow = at;
      _cellController.clear();
    });
    _normalizeAll();
  }

  void _deleteRow() {
    if (_rows <= 1) return;
    setState(() {
      _cells.removeAt(_selectedRow);
      _fills.removeAt(_selectedRow);
      _textColors.removeAt(_selectedRow);
      _fontSizes.removeAt(_selectedRow);
      _alignments.removeAt(_selectedRow);
      _rowWeights.removeAt(_selectedRow);
      _rows -= 1;
      _selectedRow = _selectedRow.clamp(0, _rows - 1);
      _cellController.text = _cells[_selectedRow][_selectedColumn];
    });
    _normalizeAll();
  }

  void _addColumn({required bool right}) {
    if (_columns >= 20) return;
    final at = (_selectedColumn + (right ? 1 : 0)).clamp(0, _columns);
    setState(() {
      for (var row = 0; row < _rows; row++) {
        _cells[row].insert(at, '');
        _fills[row].insert(at, 0);
        _textColors[row].insert(at, 0);
        _fontSizes[row].insert(at, 0);
        _alignments[row].insert(at, '');
      }
      _columnWeights.insert(at, 1);
      _columns += 1;
      _selectedColumn = at;
      _cellController.clear();
    });
    _normalizeAll();
  }

  void _deleteColumn() {
    if (_columns <= 1) return;
    setState(() {
      for (var row = 0; row < _rows; row++) {
        _cells[row].removeAt(_selectedColumn);
        _fills[row].removeAt(_selectedColumn);
        _textColors[row].removeAt(_selectedColumn);
        _fontSizes[row].removeAt(_selectedColumn);
        _alignments[row].removeAt(_selectedColumn);
      }
      _columnWeights.removeAt(_selectedColumn);
      _columns -= 1;
      _selectedColumn = _selectedColumn.clamp(0, _columns - 1);
      _cellController.text = _cells[_selectedRow][_selectedColumn];
    });
    _normalizeAll();
  }

  void _resizeRow(double factor) {
    setState(() {
      _rowWeights[_selectedRow] = (_rowWeights[_selectedRow] * factor).clamp(
        0.4,
        4.0,
      );
    });
  }

  void _resizeColumn(double factor) {
    setState(() {
      _columnWeights[_selectedColumn] =
          (_columnWeights[_selectedColumn] * factor).clamp(0.4, 4.0);
    });
  }

  void _apply() {
    final element = _currentElement;
    if (element == null) {
      Navigator.of(context).pop();
      return;
    }
    _normalizeAll();
    ref
        .read(presentationControllerProvider.notifier)
        .updateElementData(
          widget.slideIndex,
          widget.elementId,
          rows: _rows,
          columns: _columns,
          cellTexts: _cells,
          cellFillColors: _fills,
          cellTextColors: _textColors,
          cellFontSizes: _fontSizes,
          cellAlignments: _alignments,
          tableColumnWeights: _columnWeights,
          tableRowWeights: _rowWeights,
          tableStyle: _tableStyle,
        );
    // The table is already selected when this sheet opens. Re-selecting it
    // would flag the Format Text pane open, which the mobile shell would then
    // present as a second sheet on top of the canvas after Done.
    Navigator.of(context).pop();
  }

  Future<void> _deleteTable() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete table?'),
        content: const Text(
          'The table and all of its cell text will be removed from this slide.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref
        .read(presentationControllerProvider.notifier)
        .deleteElement(widget.slideIndex, widget.elementId);
    ref.read(editorControllerProvider.notifier).selectElement(null);
    if (mounted) Navigator.of(context).pop();
  }

  SlideElement _previewElement(SlideElement source) {
    return source.copyWith(
      rows: _rows,
      columns: _columns,
      cellTexts: _cells,
      cellFillColors: _fills,
      cellTextColors: _textColors,
      cellFontSizes: _fontSizes,
      cellAlignments: _alignments,
      tableColumnWeights: _columnWeights,
      tableRowWeights: _rowWeights,
      tableStyle: _tableStyle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final element = ref.watch(
      presentationControllerProvider.select((deck) {
        if (widget.slideIndex < 0 || widget.slideIndex >= deck.slides.length) {
          return null;
        }
        final slide = deck.slides[widget.slideIndex];
        for (final candidate in slide.elements) {
          if (candidate.id == widget.elementId) return candidate;
        }
        return null;
      }),
    );
    if (element == null) {
      return const SizedBox.shrink();
    }

    final media = MediaQuery.of(context);
    final available =
        media.size.height - media.padding.top - media.viewInsets.bottom;
    final sheetHeight = math.max(360.0, available * 0.92);
    final preview = _previewElement(element);
    final cellLabel =
        '${String.fromCharCode(65 + _selectedColumn)}'
        '${_selectedRow + 1}';

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: math.min(sheetHeight, media.size.height * 0.96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(cellLabel),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _previewBox(preview, media),
                    const SizedBox(height: 10),
                    _cellTextField(cellLabel),
                    const SizedBox(height: 10),
                    _cellFormatting(cellLabel),
                    const SizedBox(height: 14),
                    _rowColumnTools(),
                    const SizedBox(height: 14),
                    _stylePicker(),
                  ],
                ),
              ),
            ),
            _footer(),
          ],
        ),
      ),
    );
  }

  Widget _header(String cellLabel) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const Icon(Icons.grid_on, size: 20, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit table',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                Text(
                  '$_rows rows × $_columns columns • cell $cellLabel',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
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

  Widget _previewBox(SlideElement preview, MediaQueryData media) {
    return Container(
      height: math.min(230.0, media.size.height * 0.24),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.max(constraints.maxWidth, _columns * 64.0);
          final height = math.max(constraints.maxHeight, _rows * 38.0);
          return SingleChildScrollView(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                height: height,
                child: SlideTable(
                  element: preview,
                  showSelection: true,
                  selectedRow: _selectedRow,
                  selectedColumn: _selectedColumn,
                  onCellTap: _selectCell,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _cellTextField(String cellLabel) {
    return TextField(
      controller: _cellController,
      onChanged: _setCellText,
      minLines: 1,
      maxLines: 3,
      textInputAction: TextInputAction.newline,
      decoration: InputDecoration(
        labelText: 'Cell $cellLabel text',
        hintText: 'Type text for this cell',
        border: const OutlineInputBorder(),
        isDense: true,
        suffixIcon: IconButton(
          tooltip: 'Clear cell',
          onPressed: () {
            _cellController.clear();
            _setCellText('');
          },
          icon: const Icon(Icons.backspace_outlined, size: 18),
        ),
      ),
    );
  }

  Widget _cellFormatting(String cellLabel) {
    final fontSize = _fontSizeAt(_selectedRow, _selectedColumn);
    final alignment = _alignmentAt(_selectedRow, _selectedColumn);
    final fill = _fills[_selectedRow][_selectedColumn];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel('Cell formatting'),
        const SizedBox(height: 6),
        Row(
          children: [
            const Text('Font', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
            _StepButton(
              icon: Icons.remove,
              tooltip: 'Smaller font',
              onPressed: () => _setFontSize(fontSize - 2),
            ),
            SizedBox(
              width: 42,
              child: Text(
                '${fontSize.round()}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            _StepButton(
              icon: Icons.add,
              tooltip: 'Larger font',
              onPressed: () => _setFontSize(fontSize + 2),
            ),
            const Spacer(),
            _AlignmentButton(
              icon: Icons.format_align_left,
              tooltip: 'Align left',
              selected: alignment == 'left',
              onPressed: () => _setAlignment(TextAlign.left),
            ),
            _AlignmentButton(
              icon: Icons.format_align_center,
              tooltip: 'Align center',
              selected: alignment == 'center',
              onPressed: () => _setAlignment(TextAlign.center),
            ),
            _AlignmentButton(
              icon: Icons.format_align_right,
              tooltip: 'Align right',
              selected: alignment == 'right',
              onPressed: () => _setAlignment(TextAlign.right),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Cell background',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _ColorDot(
              color: null,
              selected: fill == 0,
              tooltip: 'No fill (table style)',
              onTap: () => _setFill(null),
            ),
            for (final color in _fillPalette)
              _ColorDot(
                color: color,
                selected: fill == color.toARGB32(),
                tooltip: 'Fill $cellLabel',
                onTap: () => _setFill(color),
              ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Text color',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _ColorDot(
              color: null,
              selected: _textColors[_selectedRow][_selectedColumn] == 0,
              tooltip: 'Default text color',
              onTap: () => _setTextColor(null),
            ),
            for (final color in _textPalette)
              _ColorDot(
                color: color,
                selected:
                    _textColors[_selectedRow][_selectedColumn] ==
                    color.toARGB32(),
                tooltip: 'Text color',
                onTap: () => _setTextColor(color),
              ),
          ],
        ),
      ],
    );
  }

  Widget _rowColumnTools() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel('Rows and columns'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _addRow(below: false),
              icon: const Icon(Icons.vertical_align_top, size: 17),
              label: const Text('Row above'),
            ),
            OutlinedButton.icon(
              onPressed: () => _addRow(below: true),
              icon: const Icon(Icons.vertical_align_bottom, size: 17),
              label: const Text('Row below'),
            ),
            OutlinedButton.icon(
              onPressed: _deleteRow,
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('Delete row'),
            ),
            OutlinedButton.icon(
              onPressed: () => _addColumn(right: false),
              icon: const Icon(Icons.keyboard_tab, size: 17),
              label: const Text('Column left'),
            ),
            OutlinedButton.icon(
              onPressed: () => _addColumn(right: true),
              icon: const Icon(Icons.keyboard_tab, size: 17),
              label: const Text('Column right'),
            ),
            OutlinedButton.icon(
              onPressed: _deleteColumn,
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('Delete column'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Row height',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            _StepButton(
              icon: Icons.remove,
              tooltip: 'Shorter row',
              onPressed: () => _resizeRow(0.8),
            ),
            _StepButton(
              icon: Icons.add,
              tooltip: 'Taller row',
              onPressed: () => _resizeRow(1.25),
            ),
          ],
        ),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Column width',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            _StepButton(
              icon: Icons.remove,
              tooltip: 'Narrower column',
              onPressed: () => _resizeColumn(0.8),
            ),
            _StepButton(
              icon: Icons.add,
              tooltip: 'Wider column',
              onPressed: () => _resizeColumn(1.25),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stylePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel('Table style'),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final preset in tableStylePresets) ...[
                ChoiceChip(
                  selected: _tableStyle == preset.id,
                  onSelected: (_) => setState(() => _tableStyle = preset.id),
                  avatar: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: preset.headerFill,
                      border: Border.all(color: preset.border),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  label: Text(preset.label),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _footer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            TextButton.icon(
              onPressed: _deleteTable,
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 18,
              ),
              label: const Text(
                'Delete table',
                style: TextStyle(color: Colors.red),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 6),
            FilledButton(onPressed: _apply, child: const Text('Done')),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
    );
  }
}

class _AlignmentButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onPressed;

  const _AlignmentButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      color: selected ? AppColors.accent : AppColors.textSecondary,
      style: IconButton.styleFrom(
        backgroundColor: selected ? AppColors.accentTint : null,
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final Color? color;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  const _ColorDot({
    required this.color,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color ?? Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.borderStrong,
              width: selected ? 3 : 1,
            ),
          ),
          child: color == null
              ? const Icon(Icons.format_color_reset, size: 15)
              : null,
        ),
      ),
    );
  }
}
