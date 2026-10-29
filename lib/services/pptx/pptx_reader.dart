// ignore_for_file: avoid_print
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:xml/xml.dart' as xml;
import 'package:uuid/uuid.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';

/// Reads a .pptx (OOXML) file and converts it to our internal Presentation model.
class PptxReader {
  static const _uuid = Uuid();

  static const int _slideWidthEmu = 9144000;
  static const int _slideHeightEmu = 6858000;

  // Convert EMU → slide canvas units (800 × 600)
  static double _fromEmuX(int emu) => emu / _slideWidthEmu * 800;
  static double _fromEmuY(int emu) => emu / _slideHeightEmu * 600;

  Future<Presentation> readPptxBytes(List<int> bytes, {String title = 'Imported'}) async {
    final archive = ZipDecoder().decodeBytes(bytes);

    // Collect all XML parts by path
    final parts = <String, String>{};
    for (final file in archive) {
      if (!file.isFile) continue;
      try {
        final content = utf8.decode(file.content as List<int>, allowMalformed: true);
        parts[file.name] = content;
      } catch (_) {}
    }

    // Parse presentation.xml to get slide order
    final presXml = parts['ppt/presentation.xml'] ?? '';
    final slideIds = _parseSlideIds(presXml, parts);

    final slides = <Slide>[];
    for (int i = 0; i < slideIds.length; i++) {
      final slideXml = parts[slideIds[i]] ?? '';
      final slide = _parseSlide(slideXml, i);
      slides.add(slide);
    }

    if (slides.isEmpty) {
      slides.add(Slide.createDefault(index: 0));
    }

    return Presentation(id: _uuid.v4(), title: title, slides: slides);
  }

  List<String> _parseSlideIds(String presXml, Map<String, String> parts) {
    if (presXml.isEmpty) return [];
    try {
      final doc = xml.XmlDocument.parse(presXml);
      final relsContent = parts['ppt/_rels/presentation.xml.rels'] ?? '';
      if (relsContent.isEmpty) return [];

      final relsDoc = xml.XmlDocument.parse(relsContent);
      final relMap = <String, String>{};
      for (final rel in relsDoc.findAllElements('Relationship')) {
        final id = rel.getAttribute('Id') ?? '';
        final target = rel.getAttribute('Target') ?? '';
        if (target.contains('slides/slide')) {
          relMap[id] = 'ppt/${target.replaceAll('../', '')}';
        }
      }

      final slideIds = <String>[];
      for (final sldId in doc.findAllElements('sldId')) {
        final rId = sldId.getAttribute('r:id') ?? sldId.getAttribute('id') ?? '';
        final path = relMap[rId];
        if (path != null) slideIds.add(path);
      }
      return slideIds;
    } catch (e) {
      print('PPTX Reader: error parsing presentation.xml: $e');
      return [];
    }
  }

  Slide _parseSlide(String slideXml, int index) {
    if (slideXml.isEmpty) return Slide.createDefault(index: index);
    try {
      final doc = xml.XmlDocument.parse(slideXml);
      final elements = <SlideElement>[];

      for (final sp in doc.findAllElements('p:sp')) {
        final el = _parseShape(sp);
        if (el != null) elements.add(el);
      }

      // Parse notes
      String notes = '';
      final notesBodies = doc.findAllElements('p:notes');
      if (notesBodies.isNotEmpty) {
        final noteTexts = notesBodies.first
            .findAllElements('a:t')
            .map((e) => e.innerText)
            .join('');
        notes = noteTexts;
      }

      return Slide(
        id: _uuid.v4(),
        index: index,
        layout: SlideLayoutType.titleSlide,
        elements: elements,
        notes: notes,
      );
    } catch (e) {
      print('PPTX Reader: error parsing slide $index: $e');
      return Slide.createDefault(index: index);
    }
  }

  SlideElement? _parseShape(xml.XmlElement sp) {
    try {
      // Get transform
      final xfrm = sp.findAllElements('a:xfrm').firstOrNull;
      if (xfrm == null) return null;

      final off = xfrm.findAllElements('a:off').firstOrNull;
      final ext = xfrm.findAllElements('a:ext').firstOrNull;

      final x = _fromEmuX(int.tryParse(off?.getAttribute('x') ?? '0') ?? 0);
      final y = _fromEmuY(int.tryParse(off?.getAttribute('y') ?? '0') ?? 0);
      final w = _fromEmuX(int.tryParse(ext?.getAttribute('cx') ?? '400000') ?? 400000);
      final h = _fromEmuY(int.tryParse(ext?.getAttribute('cy') ?? '200000') ?? 200000);
      final rotRaw = int.tryParse(xfrm.getAttribute('rot') ?? '0') ?? 0;
      final rot = rotRaw / 60000.0;

      // Collect all text
      final paragraphs = sp.findAllElements('a:p');
      final textParts = <String>[];
      for (final para in paragraphs) {
        final runs = para.findAllElements('a:t').map((e) => e.innerText).join('');
        if (runs.isNotEmpty) textParts.add(runs);
      }
      final text = textParts.join('\n');

      // Text formatting from first run
      final firstRpr = sp.findAllElements('a:rPr').firstOrNull;
      final sz = double.tryParse(firstRpr?.getAttribute('sz') ?? '2400') ?? 2400;
      final fontSize = sz / 100;
      final isBold = firstRpr?.getAttribute('b') == '1';
      final isItalic = firstRpr?.getAttribute('i') == '1';
      final isUnderline = firstRpr?.getAttribute('u') == 'sng';
      final isStrikethrough = (firstRpr?.getAttribute('strike') ?? '').isNotEmpty;

      // Font color
      Color fontColor = const Color(0xFF111111);
      final srgbClr = firstRpr?.findAllElements('a:srgbClr').firstOrNull;
      if (srgbClr != null) {
        final hex = srgbClr.getAttribute('val') ?? 'FF111111';
        fontColor = Color(int.parse('FF$hex', radix: 16));
      }

      // Font family
      final latin = firstRpr?.findAllElements('a:latin').firstOrNull;
      final fontFamily = latin?.getAttribute('typeface') ?? 'Calibri';

      // Alignment from first paragraph
      final firstPpr = sp.findAllElements('a:pPr').firstOrNull;
      final algn = firstPpr?.getAttribute('algn') ?? 'l';
      TextAlign alignment = TextAlign.left;
      if (algn == 'ctr') {
        alignment = TextAlign.center;
      } else if (algn == 'r') {
        alignment = TextAlign.right;
      } else if (algn == 'just') {
        alignment = TextAlign.justify;
      }

      // Detect if it's a text box vs shape
      final nvSpPr = sp.findAllElements('p:cNvSpPr').firstOrNull;
      final isTxBox = nvSpPr?.getAttribute('txBox') == '1';

      return SlideElement(
        id: _uuid.v4(),
        type: isTxBox ? SlideElementType.text : SlideElementType.shape,
        x: x.clamp(0, 760),
        y: y.clamp(0, 560),
        width: w.clamp(40, 800),
        height: h.clamp(20, 600),
        rotation: rot,
        text: text,
        fontFamily: fontFamily,
        fontSize: fontSize.clamp(8, 96),
        isBold: isBold,
        isItalic: isItalic,
        isUnderline: isUnderline,
        isStrikethrough: isStrikethrough,
        fontColor: fontColor,
        alignment: alignment,
      );
    } catch (e) {
      print('PPTX Reader: error parsing shape: $e');
      return null;
    }
  }
}
