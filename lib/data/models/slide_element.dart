import 'package:flutter/material.dart';

enum SlideElementType {
  text,
  shape,
  image,
  table,
  audio,
  video,
  zoom,
  chart,
  smartart,
  model3d,
  icon,
}

class SlideElement {
  final String id;
  final SlideElementType type;
  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation; // In degrees
  final String text;
  final String fontFamily;
  final double fontSize;
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final bool hasShadow;
  final double letterSpacing;
  final Color fontColor;
  final TextAlign alignment;
  final bool isBullet;
  final bool isNumbered;
  final double lineSpacing;
  final bool isPlaceholder;
  final String placeholderHint;
  final bool isVerticalText;

  // Insert-tab extras
  final String imagePath; // local file path or network URL
  final int rows; // table rows
  final int columns; // table columns
  final String linkUrl; // hyperlink target
  final String actionType; // slide action (next, previous, url, ...)
  final String mediaPath; // audio/video file path
  final int zoomTargetSlide; // slide index for slide zoom (-1 = none)

  // Functional data for richer inserted objects and Arrange grouping.
  final String groupId; // shared id for grouped objects
  final List<List<String>> cellTexts; // editable table contents

  // Table presentation data. Each per-cell list is optional and may be
  // smaller than the table; missing entries inherit the table style defaults.
  // Colours are stored as ARGB integers with 0 meaning "inherit".
  final List<List<int>> cellFillColors;
  final List<List<int>> cellTextColors;
  final List<List<double>> cellFontSizes;
  final List<List<String>> cellAlignments;
  final List<double> tableColumnWeights;
  final List<double> tableRowWeights;
  final String tableStyle;

  final List<String> chartLabels; // chart category labels
  final List<double> chartValues; // chart values
  final List<String> smartArtSteps; // editable SmartArt steps
  final String iconName; // key from Insert → Icons gallery

  // Home ribbon appearance controls.
  final Color fillColor;
  final Color outlineColor;
  final String effectStyle; // none, shadow, soft, glow, bevel
  final String verticalAlignment; // top, middle, bottom
  final int textColumns; // 1-4

  const SlideElement({
    required this.id,
    this.type = SlideElementType.text,
    this.x = 0,
    this.y = 0,
    this.width = 400,
    this.height = 100,
    this.rotation = 0.0,
    this.text = '',
    this.fontFamily = 'Calibri',
    this.fontSize = 24,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.hasShadow = false,
    this.letterSpacing = 0.0,
    this.fontColor = const Color(0xFF111111),
    this.alignment = TextAlign.left,
    this.isBullet = false,
    this.isNumbered = false,
    this.lineSpacing = 1.2,
    this.isPlaceholder = false,
    this.placeholderHint = '',
    this.isVerticalText = false,
    this.imagePath = '',
    this.rows = 2,
    this.columns = 3,
    this.linkUrl = '',
    this.actionType = '',
    this.mediaPath = '',
    this.zoomTargetSlide = -1,
    this.groupId = '',
    this.cellTexts = const [],
    this.cellFillColors = const [],
    this.cellTextColors = const [],
    this.cellFontSizes = const [],
    this.cellAlignments = const [],
    this.tableColumnWeights = const [],
    this.tableRowWeights = const [],
    this.tableStyle = 'medium',
    this.chartLabels = const [],
    this.chartValues = const [],
    this.smartArtSteps = const [],
    this.iconName = '',
    this.fillColor = const Color(0x804472C4),
    this.outlineColor = const Color(0xFF2E5B9A),
    this.effectStyle = 'none',
    this.verticalAlignment = 'middle',
    this.textColumns = 1,
  });

  SlideElement copyWith({
    String? id,
    SlideElementType? type,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    String? text,
    String? fontFamily,
    double? fontSize,
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    bool? hasShadow,
    double? letterSpacing,
    Color? fontColor,
    TextAlign? alignment,
    bool? isBullet,
    bool? isNumbered,
    double? lineSpacing,
    bool? isPlaceholder,
    String? placeholderHint,
    bool? isVerticalText,
    String? imagePath,
    int? rows,
    int? columns,
    String? linkUrl,
    String? actionType,
    String? mediaPath,
    int? zoomTargetSlide,
    String? groupId,
    List<List<String>>? cellTexts,
    List<List<int>>? cellFillColors,
    List<List<int>>? cellTextColors,
    List<List<double>>? cellFontSizes,
    List<List<String>>? cellAlignments,
    List<double>? tableColumnWeights,
    List<double>? tableRowWeights,
    String? tableStyle,
    List<String>? chartLabels,
    List<double>? chartValues,
    List<String>? smartArtSteps,
    String? iconName,
    Color? fillColor,
    Color? outlineColor,
    String? effectStyle,
    String? verticalAlignment,
    int? textColumns,
  }) {
    return SlideElement(
      id: id ?? this.id,
      type: type ?? this.type,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      isStrikethrough: isStrikethrough ?? this.isStrikethrough,
      hasShadow: hasShadow ?? this.hasShadow,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      fontColor: fontColor ?? this.fontColor,
      alignment: alignment ?? this.alignment,
      isBullet: isBullet ?? this.isBullet,
      isNumbered: isNumbered ?? this.isNumbered,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      isPlaceholder: isPlaceholder ?? this.isPlaceholder,
      placeholderHint: placeholderHint ?? this.placeholderHint,
      isVerticalText: isVerticalText ?? this.isVerticalText,
      imagePath: imagePath ?? this.imagePath,
      rows: rows ?? this.rows,
      columns: columns ?? this.columns,
      linkUrl: linkUrl ?? this.linkUrl,
      actionType: actionType ?? this.actionType,
      mediaPath: mediaPath ?? this.mediaPath,
      zoomTargetSlide: zoomTargetSlide ?? this.zoomTargetSlide,
      groupId: groupId ?? this.groupId,
      cellTexts: cellTexts ?? this.cellTexts,
      cellFillColors: cellFillColors ?? this.cellFillColors,
      cellTextColors: cellTextColors ?? this.cellTextColors,
      cellFontSizes: cellFontSizes ?? this.cellFontSizes,
      cellAlignments: cellAlignments ?? this.cellAlignments,
      tableColumnWeights: tableColumnWeights ?? this.tableColumnWeights,
      tableRowWeights: tableRowWeights ?? this.tableRowWeights,
      tableStyle: tableStyle ?? this.tableStyle,
      chartLabels: chartLabels ?? this.chartLabels,
      chartValues: chartValues ?? this.chartValues,
      smartArtSteps: smartArtSteps ?? this.smartArtSteps,
      iconName: iconName ?? this.iconName,
      fillColor: fillColor ?? this.fillColor,
      outlineColor: outlineColor ?? this.outlineColor,
      effectStyle: effectStyle ?? this.effectStyle,
      verticalAlignment: verticalAlignment ?? this.verticalAlignment,
      textColumns: textColumns ?? this.textColumns,
    );
  }

  /// Full-fidelity JSON used by the app's PPTX extension metadata. Standard
  /// OOXML cannot represent every object this editor supports, so the writer
  /// stores this alongside the normal drawing shapes. It also keeps element
  /// ids stable so animations continue to point at the correct object after a
  /// save/reopen round-trip.
  Map<String, Object?> toJson() {
    return {
      'id': id,
      'type': type.name,
      'x': x,
      'y': y,
      'width': width,
      'height': height,
      'rotation': rotation,
      'text': text,
      'fontFamily': fontFamily,
      'fontSize': fontSize,
      'isBold': isBold,
      'isItalic': isItalic,
      'isUnderline': isUnderline,
      'isStrikethrough': isStrikethrough,
      'hasShadow': hasShadow,
      'letterSpacing': letterSpacing,
      'fontColor': fontColor.toARGB32(),
      'alignment': alignment.name,
      'isBullet': isBullet,
      'isNumbered': isNumbered,
      'lineSpacing': lineSpacing,
      'isPlaceholder': isPlaceholder,
      'placeholderHint': placeholderHint,
      'isVerticalText': isVerticalText,
      'imagePath': imagePath,
      'rows': rows,
      'columns': columns,
      'linkUrl': linkUrl,
      'actionType': actionType,
      'mediaPath': mediaPath,
      'zoomTargetSlide': zoomTargetSlide,
      'groupId': groupId,
      'cellTexts': cellTexts,
      'cellFillColors': cellFillColors,
      'cellTextColors': cellTextColors,
      'cellFontSizes': cellFontSizes,
      'cellAlignments': cellAlignments,
      'tableColumnWeights': tableColumnWeights,
      'tableRowWeights': tableRowWeights,
      'tableStyle': tableStyle,
      'chartLabels': chartLabels,
      'chartValues': chartValues,
      'smartArtSteps': smartArtSteps,
      'iconName': iconName,
      'fillColor': fillColor.toARGB32(),
      'outlineColor': outlineColor.toARGB32(),
      'effectStyle': effectStyle,
      'verticalAlignment': verticalAlignment,
      'textColumns': textColumns,
    };
  }

  factory SlideElement.fromJson(Map<String, Object?> json) {
    double asDouble(Object? value, double fallback) =>
        value is num ? value.toDouble() : fallback;
    int asInt(Object? value, int fallback) =>
        value is num ? value.toInt() : fallback;
    bool asBool(Object? value, bool fallback) =>
        value is bool ? value : fallback;
    String asString(Object? value, String fallback) =>
        value is String ? value : fallback;
    Color asColor(Object? value, Color fallback) =>
        value is int ? Color(value) : fallback;

    final typeName = asString(json['type'], SlideElementType.text.name);
    final type = SlideElementType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => SlideElementType.text,
    );
    final alignmentName = asString(json['alignment'], TextAlign.left.name);
    final alignment = TextAlign.values.firstWhere(
      (value) => value.name == alignmentName,
      orElse: () => TextAlign.left,
    );

    final rawCells = json['cellTexts'];
    final cellTexts = rawCells is List
        ? rawCells
              .whereType<List>()
              .map((row) => row.map((cell) => cell?.toString() ?? '').toList())
              .toList()
        : const <List<String>>[];

    List<List<int>> intGrid(Object? raw) => raw is List
        ? raw
              .whereType<List>()
              .map(
                (row) => row
                    .map((value) => value is num ? value.toInt() : 0)
                    .toList(),
              )
              .toList()
        : const <List<int>>[];
    List<List<double>> doubleGrid(Object? raw) => raw is List
        ? raw
              .whereType<List>()
              .map(
                (row) => row
                    .map((value) => value is num ? value.toDouble() : 0.0)
                    .toList(),
              )
              .toList()
        : const <List<double>>[];
    List<List<String>> stringGrid(Object? raw) => raw is List
        ? raw
              .whereType<List>()
              .map(
                (row) => row.map((value) => value?.toString() ?? '').toList(),
              )
              .toList()
        : const <List<String>>[];
    List<double> doubleList(Object? raw) => raw is List
        ? raw.whereType<num>().map((value) => value.toDouble()).toList()
        : const <double>[];

    final cellFillColors = intGrid(json['cellFillColors']);
    final cellTextColors = intGrid(json['cellTextColors']);
    final cellFontSizes = doubleGrid(json['cellFontSizes']);
    final cellAlignments = stringGrid(json['cellAlignments']);
    final tableColumnWeights = doubleList(json['tableColumnWeights']);
    final tableRowWeights = doubleList(json['tableRowWeights']);

    final rawLabels = json['chartLabels'];
    final chartLabels = rawLabels is List
        ? rawLabels.map((value) => value?.toString() ?? '').toList()
        : const <String>[];
    final rawValues = json['chartValues'];
    final chartValues = rawValues is List
        ? rawValues.whereType<num>().map((value) => value.toDouble()).toList()
        : const <double>[];
    final rawSteps = json['smartArtSteps'];
    final smartArtSteps = rawSteps is List
        ? rawSteps.map((value) => value?.toString() ?? '').toList()
        : const <String>[];

    return SlideElement(
      id: asString(json['id'], ''),
      type: type,
      x: asDouble(json['x'], 0),
      y: asDouble(json['y'], 0),
      width: asDouble(json['width'], 400),
      height: asDouble(json['height'], 100),
      rotation: asDouble(json['rotation'], 0),
      text: asString(json['text'], ''),
      fontFamily: asString(json['fontFamily'], 'Calibri'),
      fontSize: asDouble(json['fontSize'], 24),
      isBold: asBool(json['isBold'], false),
      isItalic: asBool(json['isItalic'], false),
      isUnderline: asBool(json['isUnderline'], false),
      isStrikethrough: asBool(json['isStrikethrough'], false),
      hasShadow: asBool(json['hasShadow'], false),
      letterSpacing: asDouble(json['letterSpacing'], 0),
      fontColor: asColor(json['fontColor'], const Color(0xFF111111)),
      alignment: alignment,
      isBullet: asBool(json['isBullet'], false),
      isNumbered: asBool(json['isNumbered'], false),
      lineSpacing: asDouble(json['lineSpacing'], 1.2),
      isPlaceholder: asBool(json['isPlaceholder'], false),
      placeholderHint: asString(json['placeholderHint'], ''),
      isVerticalText: asBool(json['isVerticalText'], false),
      imagePath: asString(json['imagePath'], ''),
      rows: asInt(json['rows'], 2),
      columns: asInt(json['columns'], 3),
      linkUrl: asString(json['linkUrl'], ''),
      actionType: asString(json['actionType'], ''),
      mediaPath: asString(json['mediaPath'], ''),
      zoomTargetSlide: asInt(json['zoomTargetSlide'], -1),
      groupId: asString(json['groupId'], ''),
      cellTexts: cellTexts,
      cellFillColors: cellFillColors,
      cellTextColors: cellTextColors,
      cellFontSizes: cellFontSizes,
      cellAlignments: cellAlignments,
      tableColumnWeights: tableColumnWeights,
      tableRowWeights: tableRowWeights,
      tableStyle: asString(json['tableStyle'], 'medium'),
      chartLabels: chartLabels,
      chartValues: chartValues,
      smartArtSteps: smartArtSteps,
      iconName: asString(json['iconName'], ''),
      fillColor: asColor(json['fillColor'], const Color(0x804472C4)),
      outlineColor: asColor(json['outlineColor'], const Color(0xFF2E5B9A)),
      effectStyle: asString(json['effectStyle'], 'none'),
      verticalAlignment: asString(json['verticalAlignment'], 'middle'),
      textColumns: asInt(json['textColumns'], 1),
    );
  }
}
