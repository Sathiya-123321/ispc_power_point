// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';

/// Exports the presentation as a PDF document.
class PdfExporter {
  /// Generate PDF bytes from a Presentation.
  Future<Uint8List> exportToPdf(
    Presentation presentation, {
    PdfPageFormat format = PdfPageFormat.a4,
    bool includeNotes = false,
    bool includeSlideNumbers = true,
    String? password,
  }) async {
    final pdf = pw.Document();

    // Slide canvas ratio: 4:3 (10" x 7.5")
    const slideFormat = PdfPageFormat(
      10 * PdfPageFormat.inch,
      7.5 * PdfPageFormat.inch,
      marginAll: 0,
    );

    for (int i = 0; i < presentation.slides.length; i++) {
      final slide = presentation.slides[i];

      pdf.addPage(
        pw.Page(
          pageFormat: slideFormat,
          build: (pw.Context ctx) {
            return pw.Stack(
              children: [
                // White background
                pw.Positioned.fill(child: pw.Container(color: PdfColors.white)),
                // Elements
                ..._buildSlideElements(slide),
                // Slide number
                if (includeSlideNumbers)
                  pw.Positioned(
                    bottom: 8,
                    right: 12,
                    child: pw.Text(
                      '${i + 1} / ${presentation.slides.length}',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

      // Notes page
      if (includeNotes && slide.notes.isNotEmpty) {
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (pw.Context ctx) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Notes – Slide ${i + 1}',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text(slide.notes, style: const pw.TextStyle(fontSize: 11)),
                ],
              );
            },
          ),
        );
      }
    }

    return pdf.save();
  }

  List<pw.Widget> _buildSlideElements(Slide slide) {
    final widgets = <pw.Widget>[];
    // Canvas: 800×600 units → 10"×7.5"
    const scaleX = 10 * PdfPageFormat.inch / 800;
    const scaleY = 7.5 * PdfPageFormat.inch / 600;

    for (final el in slide.elements) {
      if (el.type == SlideElementType.text) {
        final displayText = el.isPlaceholder && el.text.isEmpty ? '' : el.text;
        if (displayText.isEmpty) continue;

        widgets.add(
          pw.Positioned(
            left: el.x * scaleX,
            top: el.y * scaleY,
            child: pw.SizedBox(
              width: el.width * scaleX,
              height: el.height * scaleY,
              child: pw.Text(
                displayText,
                style: pw.TextStyle(
                  fontSize: el.fontSize * 0.72, // 96dpi → 72pt
                  fontWeight: el.isBold
                      ? pw.FontWeight.bold
                      : pw.FontWeight.normal,
                  fontStyle: el.isItalic
                      ? pw.FontStyle.italic
                      : pw.FontStyle.normal,
                  color: _toPdfColor(el.fontColor),
                ),
                textAlign: _toPdfAlign(el.alignment),
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  static PdfColor _toPdfColor(Color c) {
    return PdfColor(c.r / 255, c.g / 255, c.b / 255);
  }

  static pw.TextAlign _toPdfAlign(TextAlign a) {
    switch (a) {
      case TextAlign.center:
        return pw.TextAlign.center;
      case TextAlign.right:
        return pw.TextAlign.right;
      case TextAlign.justify:
        return pw.TextAlign.justify;
      default:
        return pw.TextAlign.left;
    }
  }

  /// Save to a temp file and return the path
  Future<String> savePdf(
    Presentation presentation, {
    bool includeNotes = false,
  }) async {
    final bytes = await exportToPdf(presentation, includeNotes: includeNotes);
    final dir = await getApplicationDocumentsDirectory();
    final safeTitle = presentation.title.replaceAll(RegExp(r'[^\w\s-]'), '');
    final file = File('${dir.path}/$safeTitle.pdf');
    await file.writeAsBytes(bytes);
    return file.path;
  }
}
