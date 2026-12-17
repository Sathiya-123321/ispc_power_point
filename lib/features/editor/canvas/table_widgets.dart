import 'package:flutter/material.dart';

import '../../../data/models/slide_element.dart';

/// One of the built-in PowerPoint-like table looks. The editor stores only the
/// preset id; per-cell overrides are stored on the element so the presentation
/// round-trips through the existing PPTX metadata extension.
class TableStylePreset {
  final String id;
  final String label;
  final Color headerFill;
  final Color bodyFill;
  final Color bandFill;
  final Color border;
  final Color headerText;
  final Color bodyText;
  final bool banded;
  final bool headerBold;

  const TableStylePreset({
    required this.id,
    required this.label,
    required this.headerFill,
    required this.bodyFill,
    required this.bandFill,
    required this.border,
    required this.headerText,
    required this.bodyText,
    this.banded = true,
    this.headerBold = true,
  });
}

const List<TableStylePreset> tableStylePresets = [
  TableStylePreset(
    id: 'medium',
    label: 'Medium blue',
    headerFill: Color(0xFF4472C4),
    bodyFill: Colors.white,
    bandFill: Color(0xFFD9E2F3),
    border: Color(0xFF8EA9DB),
    headerText: Colors.white,
    bodyText: Color(0xFF1F2937),
  ),
  TableStylePreset(
    id: 'orange',
    label: 'Orange',
    headerFill: Color(0xFFED7D31),
    bodyFill: Colors.white,
    bandFill: Color(0xFFFBE5D6),
    border: Color(0xFFF4B183),
    headerText: Colors.white,
    bodyText: Color(0xFF3B2A20),
  ),
  TableStylePreset(
    id: 'green',
    label: 'Green',
    headerFill: Color(0xFF2E7D52),
    bodyFill: Colors.white,
    bandFill: Color(0xFFE2EFDA),
    border: Color(0xFFA9D08E),
    headerText: Colors.white,
    bodyText: Color(0xFF1E3328),
  ),
  TableStylePreset(
    id: 'dark',
    label: 'Dark',
    headerFill: Color(0xFF262626),
    bodyFill: Color(0xFF404040),
    bandFill: Color(0xFF595959),
    border: Color(0xFFBFBFBF),
    headerText: Colors.white,
    bodyText: Colors.white,
  ),
  TableStylePreset(
    id: 'minimal',
    label: 'Light grid',
    headerFill: Color(0xFFF3F2F1),
    bodyFill: Colors.white,
    bandFill: Color(0xFFF8F7F6),
    border: Color(0xFFBFBFBF),
    headerText: Color(0xFF201F1E),
    bodyText: Color(0xFF201F1E),
  ),
  TableStylePreset(
    id: 'plain',
    label: 'No fill',
    headerFill: Colors.white,
    bodyFill: Colors.white,
    bandFill: Colors.white,
    border: Color(0xFFA6A6A6),
    headerText: Color(0xFF201F1E),
    bodyText: Color(0xFF201F1E),
    banded: false,
    headerBold: false,
  ),
];

TableStylePreset tableStylePreset(String id) {
  return tableStylePresets.firstWhere(
    (preset) => preset.id == id,
    orElse: () => tableStylePresets.first,
  );
}

int tableRows(SlideElement element) => element.rows.clamp(1, 30);

int tableColumns(SlideElement element) => element.columns.clamp(1, 20);

String tableCellText(SlideElement element, int row, int column) {
  if (row >= 0 &&
      row < element.cellTexts.length &&
      column >= 0 &&
      column < element.cellTexts[row].length) {
    return element.cellTexts[row][column];
  }
  return '';
}

int _cellInt(List<List<int>> grid, int row, int column) {
  if (row >= 0 &&
      row < grid.length &&
      column >= 0 &&
      column < grid[row].length) {
    return grid[row][column];
  }
  return 0;
}

double _cellDouble(
  List<List<double>> grid,
  int row,
  int column,
  double fallback,
) {
  if (row >= 0 &&
      row < grid.length &&
      column >= 0 &&
      column < grid[row].length) {
    final value = grid[row][column];
    if (value > 0) return value;
  }
  return fallback;
}

String _cellString(
  List<List<String>> grid,
  int row,
  int column,
  String fallback,
) {
  if (row >= 0 &&
      row < grid.length &&
      column >= 0 &&
      column < grid[row].length) {
    final value = grid[row][column];
    if (value.isNotEmpty) return value;
  }
  return fallback;
}

Color tableCellFill(
  SlideElement element,
  TableStylePreset preset,
  int row,
  int column,
) {
  final custom = _cellInt(element.cellFillColors, row, column);
  if (custom != 0) return Color(custom);
  if (row == 0) return preset.headerFill;
  if (preset.banded && row.isOdd) return preset.bandFill;
  return preset.bodyFill;
}

Color tableCellTextColor(
  SlideElement element,
  TableStylePreset preset,
  int row,
  int column,
) {
  final custom = _cellInt(element.cellTextColors, row, column);
  if (custom != 0) return Color(custom);
  return row == 0 ? preset.headerText : preset.bodyText;
}

double tableCellFontSize(SlideElement element, int row, int column) {
  final fallback = element.fontSize <= 0
      ? 14.0
      : element.fontSize.clamp(10.0, 16.0);
  return _cellDouble(
    element.cellFontSizes,
    row,
    column,
    fallback,
  ).clamp(8.0, 72.0);
}

TextAlign tableCellAlignment(SlideElement element, int row, int column) {
  final value = _cellString(
    element.cellAlignments,
    row,
    column,
    element.alignment.name,
  );
  return TextAlign.values.firstWhere(
    (alignment) => alignment.name == value,
    orElse: () => TextAlign.left,
  );
}

List<double> normalizedTableWeights(List<double> raw, int count) {
  if (count <= 0) return const [];
  final values = List<double>.generate(count, (index) {
    if (index < raw.length && raw[index] > 0) return raw[index].clamp(0.2, 8.0);
    return 1.0;
  });
  return values;
}

/// Read-only table rendering shared by the canvas thumbnail, slide previews,
/// slide show and the table editor's live preview.
class SlideTable extends StatelessWidget {
  final SlideElement element;
  final int? selectedRow;
  final int? selectedColumn;
  final void Function(int row, int column)? onCellTap;
  final bool showSelection;

  const SlideTable({
    super.key,
    required this.element,
    this.selectedRow,
    this.selectedColumn,
    this.onCellTap,
    this.showSelection = false,
  });

  @override
  Widget build(BuildContext context) {
    final rows = tableRows(element);
    final columns = tableColumns(element);
    final preset = tableStylePreset(element.tableStyle);
    final columnWeights = normalizedTableWeights(
      element.tableColumnWeights,
      columns,
    );
    final rowWeights = normalizedTableWeights(element.tableRowWeights, rows);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: preset.border, width: 1),
        color: preset.bodyFill,
      ),
      child: Column(
        children: List.generate(rows, (row) {
          return Expanded(
            flex: (rowWeights[row] * 1000).round().clamp(1, 8000),
            child: Row(
              children: List.generate(columns, (column) {
                final selected =
                    showSelection &&
                    selectedRow == row &&
                    selectedColumn == column;
                final text = tableCellText(element, row, column);
                final textStyle = TextStyle(
                  fontFamily: element.fontFamily,
                  fontSize: tableCellFontSize(element, row, column),
                  fontWeight: row == 0 && preset.headerBold
                      ? FontWeight.w600
                      : FontWeight.normal,
                  color: tableCellTextColor(element, preset, row, column),
                );
                final cell = Container(
                  alignment: _alignmentFor(
                    tableCellAlignment(element, row, column),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tableCellFill(element, preset, row, column),
                    border: Border(
                      right: column == columns - 1
                          ? BorderSide.none
                          : BorderSide(color: preset.border, width: 0.8),
                      bottom: row == rows - 1
                          ? BorderSide.none
                          : BorderSide(color: preset.border, width: 0.8),
                    ),
                  ),
                  child: Text(
                    text,
                    textAlign: tableCellAlignment(element, row, column),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                );
                final selectedCell = selected
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFFC43E1C),
                            width: 2.5,
                          ),
                        ),
                        child: cell,
                      )
                    : cell;
                final flex = (columnWeights[column] * 1000).round().clamp(
                  1,
                  8000,
                );
                if (onCellTap == null) {
                  return Expanded(flex: flex, child: selectedCell);
                }
                return Expanded(
                  flex: flex,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onCellTap!(row, column),
                    child: selectedCell,
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Alignment _alignmentFor(TextAlign alignment) => switch (alignment) {
    TextAlign.center => Alignment.center,
    TextAlign.right => Alignment.centerRight,
    TextAlign.justify => Alignment.center,
    _ => Alignment.centerLeft,
  };
}

/// In-place editable table used by the slide canvas. Every cell owns a
/// controller so tapping a cell puts the caret in it without resetting the
/// other cells' text.
class EditableSlideTable extends StatefulWidget {
  final SlideElement element;
  final bool isSelected;
  final void Function(int row, int column, String value) onCellChanged;
  final VoidCallback onSelect;

  /// Called once when typing starts in a newly focused cell so the controller
  /// can open a single undo step for that editing gesture.
  final VoidCallback? onCellEditStart;

  const EditableSlideTable({
    super.key,
    required this.element,
    required this.isSelected,
    required this.onCellChanged,
    required this.onSelect,
    this.onCellEditStart,
  });

  @override
  State<EditableSlideTable> createState() => _EditableSlideTableState();
}

class _EditableSlideTableState extends State<EditableSlideTable> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FocusNode> _focusNodes = {};
  String? _editingCell;

  @override
  void didUpdateWidget(covariant EditableSlideTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.id != widget.element.id) {
      for (final controller in _controllers.values) {
        controller.dispose();
      }
      for (final node in _focusNodes.values) {
        node.dispose();
      }
      _controllers.clear();
      _focusNodes.clear();
      _editingCell = null;
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(int row, int column, String value) {
    final key = '$row:$column';
    final controller = _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: value),
    );
    _focusNodes.putIfAbsent(key, () {
      final focusNode = FocusNode();
      focusNode.addListener(() {
        if (focusNode.hasFocus) {
          _editingCell = key;
        } else if (_editingCell == key) {
          _editingCell = null;
        }
      });
      return focusNode;
    });
    // Keep the field in sync with undo/redo or a change made in the table
    // editor while this cell still owns focus.
    if (controller.text != value) {
      controller.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final element = widget.element;
    final rows = tableRows(element);
    final columns = tableColumns(element);
    final preset = tableStylePreset(element.tableStyle);
    final columnWeights = normalizedTableWeights(
      element.tableColumnWeights,
      columns,
    );
    final rowWeights = normalizedTableWeights(element.tableRowWeights, rows);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: preset.border, width: 1),
        color: preset.bodyFill,
      ),
      child: Column(
        children: List.generate(rows, (row) {
          return Expanded(
            flex: (rowWeights[row] * 1000).round().clamp(1, 8000),
            child: Row(
              children: List.generate(columns, (column) {
                final value = tableCellText(element, row, column);
                final controller = _controllerFor(row, column, value);
                final focusNode = _focusNodes['$row:$column']!;
                final fill = tableCellFill(element, preset, row, column);
                final alignment = tableCellAlignment(element, row, column);
                final style = TextStyle(
                  fontFamily: element.fontFamily,
                  fontSize: tableCellFontSize(element, row, column),
                  fontWeight: row == 0 && preset.headerBold
                      ? FontWeight.w600
                      : FontWeight.normal,
                  color: tableCellTextColor(element, preset, row, column),
                );
                return Expanded(
                  flex: (columnWeights[column] * 1000).round().clamp(1, 8000),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fill,
                      border: Border(
                        right: column == columns - 1
                            ? BorderSide.none
                            : BorderSide(color: preset.border, width: 0.8),
                        bottom: row == rows - 1
                            ? BorderSide.none
                            : BorderSide(color: preset.border, width: 0.8),
                      ),
                    ),
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onTap: widget.onSelect,
                      onChanged: (text) {
                        if (_editingCell == '$row:$column') {
                          _editingCell = null;
                          widget.onCellEditStart?.call();
                        }
                        widget.onCellChanged(row, column, text);
                      },
                      textAlign: alignment,
                      textAlignVertical: TextAlignVertical.center,
                      keyboardType: TextInputType.multiline,
                      maxLines: null,
                      expands: true,
                      cursorColor: const Color(0xFFC43E1C),
                      style: style,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        filled: false,
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}
