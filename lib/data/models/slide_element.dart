import 'package:flutter/material.dart';

enum SlideElementType { text, shape, image, table }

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
    );
  }
}
