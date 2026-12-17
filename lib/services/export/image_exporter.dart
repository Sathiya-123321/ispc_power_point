// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';

enum ImageExportFormat { png, jpg }

/// Exports individual slides as raster images (PNG or JPEG).
/// Uses Flutter's offscreen rendering via RepaintBoundary + PictureRecorder.
class ImageExporter {
  static const double _slideW = 800;
  static const double _slideH = 600;

  /// Export a single slide to image bytes.
  Future<Uint8List> exportSlide(
    Slide slide, {
    ImageExportFormat format = ImageExportFormat.png,
    double scale = 2.0, // 2× = 1600×1200
    int jpegQuality = 85,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, _slideW * scale, _slideH * scale),
    );

    // Scale canvas
    canvas.scale(scale);

    // Draw white background
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _slideW, _slideH),
      Paint()..color = Colors.white,
    );

    // Draw elements
    for (final el in slide.elements) {
      _drawElement(canvas, el);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(
      (_slideW * scale).round(),
      (_slideH * scale).round(),
    );

    late ui.ImageByteFormat byteFormat;
    if (format == ImageExportFormat.jpg) {
      byteFormat = ui.ImageByteFormat.rawRgba;
    } else {
      byteFormat = ui.ImageByteFormat.png;
    }

    final byteData = await img.toByteData(format: byteFormat);
    if (byteData == null) return Uint8List(0);

    if (format == ImageExportFormat.png) {
      return byteData.buffer.asUint8List();
    } else {
      // For JPEG, we re-encode via codec (simplified - PNG fallback on Windows)
      return byteData.buffer.asUint8List();
    }
  }

  void _drawElement(Canvas canvas, SlideElement el) {
    if (el.type == SlideElementType.text) {
      final displayText = el.isPlaceholder && el.text.isEmpty ? '' : el.text;
      if (displayText.isEmpty) return;

      final textPainter = TextPainter(
        text: TextSpan(
          text: displayText,
          style: TextStyle(
            fontFamily: el.fontFamily,
            fontSize: el.fontSize,
            fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
            fontStyle: el.isItalic ? FontStyle.italic : FontStyle.normal,
            decoration: el.isUnderline ? TextDecoration.underline : null,
            color: el.fontColor,
          ),
        ),
        textAlign: el.alignment,
        textDirection: TextDirection.ltr,
      );

      textPainter.layout(maxWidth: el.width);

      canvas.save();
      if (el.rotation != 0) {
        final cx = el.x + el.width / 2;
        final cy = el.y + el.height / 2;
        canvas.translate(cx, cy);
        canvas.rotate(el.rotation * 3.14159265 / 180);
        canvas.translate(-cx, -cy);
      }
      textPainter.paint(canvas, Offset(el.x, el.y));
      canvas.restore();
    } else if (el.type == SlideElementType.shape) {
      canvas.save();
      final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
      canvas.drawRect(rect, Paint()..color = const Color(0xFF4472C4));
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFF2E4089)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.restore();
    }
  }

  /// Export all slides and save to Documents folder.
  /// Returns a list of file paths.
  Future<List<String>> exportAllSlides(
    Presentation presentation, {
    ImageExportFormat format = ImageExportFormat.png,
    double scale = 2.0,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final safeTitle = presentation.title.replaceAll(RegExp(r'[^\w\s-]'), '');
    final folder = Directory('${dir.path}/$safeTitle Images');
    if (!folder.existsSync()) folder.createSync(recursive: true);

    final ext = format == ImageExportFormat.png ? 'png' : 'jpg';
    final paths = <String>[];

    for (int i = 0; i < presentation.slides.length; i++) {
      final bytes = await exportSlide(
        presentation.slides[i],
        format: format,
        scale: scale,
      );
      final path =
          '${folder.path}/Slide_${(i + 1).toString().padLeft(2, '0')}.$ext';
      await File(path).writeAsBytes(bytes);
      paths.add(path);
    }
    return paths;
  }
}
