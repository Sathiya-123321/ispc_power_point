// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';

enum HandoutLayout {
  onePerPage,
  twoPerPage,
  threePerPage,
  fourPerPage,
  sixPerPage,
  ninePerPage,
}

/// Builds a handout PDF with multiple slides per page, optional notes lines.
class HandoutBuilder {
  static const _slideW = 800.0;
  static const _slideH = 600.0;

  Future<Uint8List> buildHandout(
    Presentation presentation, {
    HandoutLayout layout = HandoutLayout.sixPerPage,
    bool includeNoteLines = true,
    bool includePageNumbers = true,
    bool includeHeader = true,
    String headerText = '',
  }) async {
    final pdf = pw.Document();
    final slidesPerPage = _slidesPerPage(layout);
    final cols = _colsForLayout(layout);

    // Chunk slides
    final chunks = <List<int>>[];
    for (int i = 0; i < presentation.slides.length; i += slidesPerPage) {
      final end = (i + slidesPerPage).clamp(0, presentation.slides.length);
      chunks.add(List.generate(end - i, (j) => i + j));
    }

    int pageNum = 1;
    for (final chunk in chunks) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(18),
          build: (pw.Context ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // Header
                if (includeHeader)
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        headerText.isNotEmpty ? headerText : presentation.title,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Handout — Page $pageNum',
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                if (includeHeader) pw.SizedBox(height: 8),

                // Slide grid
                pw.Expanded(
                  child: pw.GridView(
                    crossAxisCount: cols,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    children: chunk.map((slideIdx) {
                      final slide = presentation.slides[slideIdx];
                      return pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          // Slide miniature
                          pw.Expanded(
                            child: pw.Container(
                              decoration: pw.BoxDecoration(
                                color: PdfColors.white,
                                border: pw.Border.all(
                                  color: PdfColors.grey400,
                                  width: 0.5,
                                ),
                              ),
                              padding: const pw.EdgeInsets.all(4),
                              child: pw.Stack(
                                children: [
                                  pw.Positioned.fill(
                                    child: pw.Container(color: PdfColors.white),
                                  ),
                                  ..._buildMiniatureElements(slide),
                                  pw.Positioned(
                                    bottom: 2,
                                    right: 4,
                                    child: pw.Text(
                                      '${slideIdx + 1}',
                                      style: const pw.TextStyle(
                                        fontSize: 6,
                                        color: PdfColors.grey600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Note lines (only for 3-per-page layout)
                          if (includeNoteLines &&
                              layout == HandoutLayout.threePerPage)
                            pw.Column(
                              children: List.generate(
                                4,
                                (i) => pw.Container(
                                  margin: const pw.EdgeInsets.only(top: 4),
                                  height: 0.5,
                                  color: PdfColors.grey400,
                                ),
                              ),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),

                // Page number footer
                if (includePageNumbers) ...[
                  pw.SizedBox(height: 6),
                  pw.Align(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      '— $pageNum —',
                      style: const pw.TextStyle(
                        fontSize: 7,
                        color: PdfColors.grey500,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      );
      pageNum++;
    }

    return pdf.save();
  }

  List<pw.Widget> _buildMiniatureElements(Slide slide) {
    final widgets = <pw.Widget>[];
    for (final el in slide.elements) {
      if (el.type == SlideElementType.text) {
        final text = el.isPlaceholder && el.text.isEmpty ? '' : el.text;
        if (text.isEmpty) continue;
        final leftFrac = el.x / _slideW;
        final topFrac = el.y / _slideH;
        final wFrac = el.width / _slideW;
        widgets.add(
          pw.Positioned(
            left: leftFrac * 100,
            top: topFrac * 100,
            child: pw.SizedBox(
              width: wFrac * 100,
              child: pw.Text(
                text,
                maxLines: 2,
                style: pw.TextStyle(
                  fontSize: (el.fontSize * 0.08).clamp(4.0, 8.0),
                  fontWeight: el.isBold
                      ? pw.FontWeight.bold
                      : pw.FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  int _slidesPerPage(HandoutLayout l) {
    switch (l) {
      case HandoutLayout.onePerPage:
        return 1;
      case HandoutLayout.twoPerPage:
        return 2;
      case HandoutLayout.threePerPage:
        return 3;
      case HandoutLayout.fourPerPage:
        return 4;
      case HandoutLayout.sixPerPage:
        return 6;
      case HandoutLayout.ninePerPage:
        return 9;
    }
  }

  int _colsForLayout(HandoutLayout l) {
    switch (l) {
      case HandoutLayout.onePerPage:
        return 1;
      case HandoutLayout.twoPerPage:
        return 2;
      case HandoutLayout.threePerPage:
        return 3;
      case HandoutLayout.fourPerPage:
        return 2;
      case HandoutLayout.sixPerPage:
        return 3;
      case HandoutLayout.ninePerPage:
        return 3;
    }
  }

  Future<String> saveHandout(
    Presentation presentation, {
    HandoutLayout layout = HandoutLayout.sixPerPage,
  }) async {
    final bytes = await buildHandout(presentation, layout: layout);
    final dir = await getApplicationDocumentsDirectory();
    final safeTitle = presentation.title.replaceAll(RegExp(r'[^\w\s-]'), '');
    final file = File('${dir.path}/${safeTitle}_Handout.pdf');
    await file.writeAsBytes(bytes);
    return file.path;
  }
}
