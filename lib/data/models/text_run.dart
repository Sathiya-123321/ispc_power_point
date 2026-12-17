import 'package:flutter/material.dart';

class SlideParagraph {
  final List<SlideTextRun> runs;
  final TextAlign alignment;
  final bool isBullet;
  final bool isNumbered;
  final double lineSpacing;
  final double indentLevel;
  final bool isVertical;

  const SlideParagraph({
    this.runs = const [],
    this.alignment = TextAlign.left,
    this.isBullet = false,
    this.isNumbered = false,
    this.lineSpacing = 1.2,
    this.indentLevel = 0.0,
    this.isVertical = false,
  });

  String get plainText => runs.map((r) => r.text).join();

  SlideParagraph copyWith({
    List<SlideTextRun>? runs,
    TextAlign? alignment,
    bool? isBullet,
    bool? isNumbered,
    double? lineSpacing,
    double? indentLevel,
    bool? isVertical,
  }) {
    return SlideParagraph(
      runs: runs ?? this.runs,
      alignment: alignment ?? this.alignment,
      isBullet: isBullet ?? this.isBullet,
      isNumbered: isNumbered ?? this.isNumbered,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      indentLevel: indentLevel ?? this.indentLevel,
      isVertical: isVertical ?? this.isVertical,
    );
  }
}

class SlideTextRun {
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

  const SlideTextRun({
    required this.text,
    this.fontFamily = 'Calibri',
    this.fontSize = 24.0,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.hasShadow = false,
    this.letterSpacing = 0.0,
    this.fontColor = const Color(0xFF111111),
  });

  TextStyle toTextStyle() {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: TextDecoration.combine([
        if (isUnderline) TextDecoration.underline,
        if (isStrikethrough) TextDecoration.lineThrough,
      ]),
      letterSpacing: letterSpacing,
      color: fontColor,
      shadows: hasShadow
          ? const [
              Shadow(
                color: Color(0x77000000),
                blurRadius: 4,
                offset: Offset(2, 2),
              ),
            ]
          : null,
    );
  }

  SlideTextRun copyWith({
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
  }) {
    return SlideTextRun(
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
    );
  }
}
