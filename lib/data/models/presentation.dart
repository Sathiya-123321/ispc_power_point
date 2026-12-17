import 'package:flutter/material.dart';

import 'slide.dart';

class Presentation {
  final String id;
  final String title;
  final List<Slide> slides;

  /// Active design theme metadata. Kept on the document so the canvas,
  /// Backstage and exporters all render the same appearance.
  final String themeName;
  final Color themePrimary;
  final Color themeSecondary;
  final String themeFont;
  final Color slideBackground;
  final bool hideBackgroundGraphics;

  /// Set by Review > Protect Presentation > Mark as Final.
  final bool isMarkedFinal;

  /// File-backed document information used by the File/Backstage screen.
  final String filePath;
  final DateTime? lastSavedAt;

  const Presentation({
    required this.id,
    required this.title,
    this.slides = const [],
    this.themeName = 'Office',
    this.themePrimary = const Color(0xFFD24726),
    this.themeSecondary = const Color(0xFF4472C4),
    this.themeFont = 'Calibri',
    this.slideBackground = Colors.white,
    this.hideBackgroundGraphics = false,
    this.isMarkedFinal = false,
    this.filePath = '',
    this.lastSavedAt,
  });

  Presentation copyWith({
    String? id,
    String? title,
    List<Slide>? slides,
    String? themeName,
    Color? themePrimary,
    Color? themeSecondary,
    String? themeFont,
    Color? slideBackground,
    bool? hideBackgroundGraphics,
    bool? isMarkedFinal,
    String? filePath,
    DateTime? lastSavedAt,
  }) {
    return Presentation(
      id: id ?? this.id,
      title: title ?? this.title,
      slides: slides ?? this.slides,
      themeName: themeName ?? this.themeName,
      themePrimary: themePrimary ?? this.themePrimary,
      themeSecondary: themeSecondary ?? this.themeSecondary,
      themeFont: themeFont ?? this.themeFont,
      slideBackground: slideBackground ?? this.slideBackground,
      hideBackgroundGraphics:
          hideBackgroundGraphics ?? this.hideBackgroundGraphics,
      isMarkedFinal: isMarkedFinal ?? this.isMarkedFinal,
      filePath: filePath ?? this.filePath,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
    );
  }
}
