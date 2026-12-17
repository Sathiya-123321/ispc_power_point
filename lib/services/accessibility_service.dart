import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models/presentation.dart';
import '../data/models/slide_element.dart';

/// Offline accessibility review used by Review > Check Accessibility.
///
/// The checks mirror the most useful PowerPoint rules: every slide should have
/// readable text, media should carry alternative text, and text should have
/// sufficient contrast against the slide background.
class AccessibilityService {
  List<String> validateAccessibility(Presentation presentation) {
    final List<String> issues = [];

    for (
      int slideIndex = 0;
      slideIndex < presentation.slides.length;
      slideIndex++
    ) {
      final slide = presentation.slides[slideIndex];
      final slideNumber = slideIndex + 1;
      final background = slide.backgroundColor ?? presentation.slideBackground;

      final textElements = slide.elements
          .where((element) => element.type == SlideElementType.text)
          .toList();
      final hasReadableText = textElements.any(
        (element) => element.text.trim().isNotEmpty,
      );

      if (!hasReadableText) {
        issues.add(
          'Slide $slideNumber: this slide has no readable text. Add a title '
          'or description so screen readers can announce it.',
        );
      }

      for (final element in slide.elements) {
        if (_needsAltText(element) && element.text.trim().isEmpty) {
          issues.add(
            'Slide $slideNumber: ${_typeLabel(element.type)} is missing '
            'alternative text. Add a short description.',
          );
        }
      }

      for (final element in textElements) {
        if (element.text.trim().isEmpty) continue;
        final ratio = _contrastRatio(element.fontColor, background);
        if (ratio < 4.5) {
          issues.add(
            'Slide $slideNumber: text "${_preview(element.text)}" has low '
            'contrast (${ratio.toStringAsFixed(1)}:1). Use darker or lighter '
            'text for readability.',
          );
        }
        if (element.fontSize < 12) {
          issues.add(
            'Slide $slideNumber: text "${_preview(element.text)}" is only '
            '${element.fontSize.toStringAsFixed(0)}pt. Use at least 12pt for '
            'projected slides.',
          );
        }
      }

      final missingTitle = slide.elements.isEmpty;
      if (missingTitle) {
        issues.add(
          'Slide $slideNumber: no objects were found. Add a title or content '
          'so the slide is not empty.',
        );
      }
    }

    return issues;
  }

  bool _needsAltText(SlideElement element) {
    switch (element.type) {
      case SlideElementType.image:
      case SlideElementType.audio:
      case SlideElementType.video:
      case SlideElementType.model3d:
      case SlideElementType.chart:
      case SlideElementType.smartart:
        return true;
      case SlideElementType.text:
      case SlideElementType.shape:
      case SlideElementType.table:
      case SlideElementType.zoom:
      case SlideElementType.icon:
        return false;
    }
  }

  String _typeLabel(SlideElementType type) {
    switch (type) {
      case SlideElementType.image:
        return 'an image';
      case SlideElementType.audio:
        return 'an audio clip';
      case SlideElementType.video:
        return 'a video clip';
      case SlideElementType.model3d:
        return 'a 3D model';
      case SlideElementType.chart:
        return 'a chart';
      case SlideElementType.smartart:
        return 'a SmartArt graphic';
      case SlideElementType.text:
        return 'a text box';
      case SlideElementType.shape:
        return 'a shape';
      case SlideElementType.table:
        return 'a table';
      case SlideElementType.zoom:
        return 'a slide zoom';
      case SlideElementType.icon:
        return 'an icon';
    }
  }

  String _preview(String text) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flat.length <= 28 ? flat : '${flat.substring(0, 25)}...';
  }

  double _contrastRatio(Color foreground, Color background) {
    final light = _relativeLuminance(foreground);
    final dark = _relativeLuminance(background);
    final brighter = light > dark ? light : dark;
    final darker = light > dark ? dark : light;
    return (brighter + 0.05) / (darker + 0.05);
  }

  double _relativeLuminance(Color color) {
    double channel(double value) {
      return value <= 0.03928
          ? value / 12.92
          : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }
}
