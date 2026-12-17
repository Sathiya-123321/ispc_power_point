// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:archive/archive.dart';

import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';
import '../../data/models/transition_effect.dart';

/// Generates a real .pptx (OOXML) file from our Presentation model.
/// The .pptx format is a ZIP archive containing XML parts.
class PptxWriter {
  // Slide dimensions in EMUs: 4:3 → 9144000 x 6858000; 16:9 → 12192000 x 6858000
  static const int _slideWidthEmu = 9144000;
  static const int _slideHeightEmu = 6858000;

  // Converts slide canvas units (800 wide × 600 tall) → EMU
  static int _toEmuX(double px) => (px / 800 * _slideWidthEmu).round();
  static int _toEmuY(double py) => (py / 600 * _slideHeightEmu).round();

  // Colour integer → OOXML hex (no leading #)
  static String _colorHex(Color c) {
    final argb = c.toARGB32();
    return argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase();
  }

  // Alignment → a:algn attribute
  static String _alignAttr(TextAlign a) {
    switch (a) {
      case TextAlign.center:
        return 'ctr';
      case TextAlign.right:
        return 'r';
      case TextAlign.justify:
        return 'just';
      default:
        return 'l';
    }
  }

  Future<List<int>> generatePptxBytes(Presentation presentation) async {
    final archive = Archive();
    final assets = _collectAssets(presentation.slides);
    final imagePaths = assets.images;
    final mediaPaths = assets.media;

    void addPart(String path, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    // ── [Content_Types].xml ──────────────────────────────────────────────────
    final contentTypes = StringBuffer();
    contentTypes.write(
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n',
    );
    contentTypes.write(
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\n',
    );
    contentTypes.write(
      '  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\n',
    );
    contentTypes.write(
      '  <Default Extension="xml" ContentType="application/xml"/>\n',
    );
    final declaredExtensions = <String>{};
    for (final assetPath in assets.bytes.keys) {
      final extension = _assetExtension(assetPath);
      if (!declaredExtensions.add(extension)) continue;
      contentTypes.write(
        '  <Default Extension="$extension" '
        'ContentType="${_mediaContentType(extension)}"/>\n',
      );
    }
    contentTypes.write(
      '  <Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>\n',
    );
    contentTypes.write(
      '  <Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>\n',
    );
    contentTypes.write(
      '  <Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>\n',
    );
    contentTypes.write(
      '  <Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>\n',
    );
    for (int i = 0; i < presentation.slides.length; i++) {
      contentTypes.write(
        '  <Override PartName="/ppt/slides/slide${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>\n',
      );
    }
    contentTypes.write('</Types>');
    addPart('[Content_Types].xml', contentTypes.toString());

    // ── _rels/.rels ──────────────────────────────────────────────────────────
    addPart(
      '_rels/.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>
</Relationships>''',
    );

    // ── ppt/_rels/presentation.xml.rels ─────────────────────────────────────
    final presRels = StringBuffer();
    presRels.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n');
    presRels.write(
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\n',
    );
    presRels.write(
      '  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>\n',
    );
    presRels.write(
      '  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="theme/theme1.xml"/>\n',
    );
    for (int i = 0; i < presentation.slides.length; i++) {
      presRels.write(
        '  <Relationship Id="rId${i + 10}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide${i + 1}.xml"/>\n',
      );
    }
    presRels.write('</Relationships>');
    addPart('ppt/_rels/presentation.xml.rels', presRels.toString());

    // ── ppt/presentation.xml ─────────────────────────────────────────────────
    final slideIdList = StringBuffer();
    for (int i = 0; i < presentation.slides.length; i++) {
      final slide = presentation.slides[i];
      final hiddenAttribute = slide.isHidden ? ' show="0"' : '';
      slideIdList.write(
        '    <p:sldId id="${256 + i}" r:id="rId${i + 10}"$hiddenAttribute/>\n',
      );
    }
    addPart(
      'ppt/presentation.xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:presentation xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
               xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
               xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
               xmlns:ispc="https://ispc.local/pptx"
               saveSubsetFonts="1">
  <p:sldMasterIdLst>
    <p:sldMasterId id="2147483648" r:id="rId1"/>
  </p:sldMasterIdLst>
  <p:sldIdLst>
$slideIdList  </p:sldIdLst>
  <p:sldSz cx="$_slideWidthEmu" cy="$_slideHeightEmu" type="screen4x3"/>
  <p:notesSz cx="6858000" cy="9144000"/>
${_buildDeckData(presentation)}</p:presentation>''',
    );

    // ── ppt/theme/theme1.xml ─────────────────────────────────────────────────
    addPart('ppt/theme/theme1.xml', _buildTheme());

    // ── ppt/slideMasters/_rels/slideMaster1.xml.rels ─────────────────────────
    addPart(
      'ppt/slideMasters/_rels/slideMaster1.xml.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/>
</Relationships>''',
    );

    // ── ppt/slideMasters/slideMaster1.xml ────────────────────────────────────
    addPart('ppt/slideMasters/slideMaster1.xml', _buildSlideMaster());

    // ── ppt/slideLayouts/_rels/slideLayout1.xml.rels ──────────────────────────
    addPart(
      'ppt/slideLayouts/_rels/slideLayout1.xml.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/>
</Relationships>''',
    );

    // ── ppt/slideLayouts/slideLayout1.xml ─────────────────────────────────────
    addPart('ppt/slideLayouts/slideLayout1.xml', _buildSlideLayout());

    // ── Slides ────────────────────────────────────────────────────────────────
    for (int i = 0; i < presentation.slides.length; i++) {
      final slide = presentation.slides[i];
      final slideXml = _buildSlide(
        slide,
        imagePaths: imagePaths,
        mediaPaths: mediaPaths,
      );
      addPart('ppt/slides/slide${i + 1}.xml', slideXml);

      // slide rels
      addPart(
        'ppt/slides/_rels/slide${i + 1}.xml.rels',
        _slideRels(
          slide,
          imagePaths: imagePaths,
          mediaPaths: mediaPaths,
        ),
      );
    }

    for (final entry in assets.bytes.entries) {
      final data = entry.value;
      archive.addFile(ArchiveFile(entry.key, data.length, data));
    }

    final encoder = ZipEncoder();
    final zipBytes = encoder.encode(archive);
    return zipBytes;
  }

  ({Map<String, String> images, Map<String, String> media, Map<String, List<int>> bytes})
      _collectAssets(List<Slide> slides) {
    final allPaths = <String, String>{};
    final bytes = <String, List<int>>{};
    int nextId = 1;

    void embed(String path) {
      if (path.isEmpty ||
          path.startsWith('http://') ||
          path.startsWith('https://') ||
          path.startsWith('data:')) {
        return;
      }
      if (allPaths.containsKey(path)) return;
      final localPath = path.startsWith('file://')
          ? Uri.parse(path).toFilePath()
          : path;
      final file = File(localPath);
      if (!file.existsSync()) return;
      try {
        final data = file.readAsBytesSync();
        if (data.isEmpty) return;
        final archivePath =
            'ppt/media/asset${nextId++}.${_assetExtension(path)}';
        allPaths[path] = archivePath;
        bytes[archivePath] = data;
      } catch (_) {
        // An unreadable asset is left at its original path so the app can
        // still show the same error it would show before saving.
      }
    }

    for (final slide in slides) {
      for (final el in slide.elements) {
        embed(el.imagePath);
        embed(el.mediaPath);
      }
    }

    final images = <String, String>{};
    final media = <String, String>{};
    for (final slide in slides) {
      for (final el in slide.elements) {
        final image = allPaths[el.imagePath];
        if (image != null) images[el.imagePath] = image;
        final medium = allPaths[el.mediaPath];
        if (medium != null) media[el.mediaPath] = medium;
      }
    }
    return (images: images, media: media, bytes: bytes);
  }

  static String _assetExtension(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'bin';
    final extension = name.substring(dot + 1).toLowerCase();
    final cleaned = extension.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return cleaned.isEmpty ? 'bin' : cleaned;
  }

  static String _mediaContentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'gif' => 'image/gif',
    'bmp' => 'image/bmp',
    'webp' => 'image/webp',
    'svg' => 'image/svg+xml',
    'm4a' || 'mp4a' => 'audio/mp4',
    'mp3' => 'audio/mpeg',
    'wav' => 'audio/wav',
    'aac' => 'audio/aac',
    'mp4' => 'video/mp4',
    'mov' => 'video/quicktime',
    'webm' => 'video/webm',
    _ => 'application/octet-stream',
  };

  static String _assetRelId(int elementIndex) => 'rId${elementIndex + 2}';

  String _slideRels(
    Slide slide, {
    required Map<String, String> imagePaths,
    required Map<String, String> mediaPaths,
  }) {
    final rels = StringBuffer();
    rels.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n');
    rels.write(
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\n',
    );
    rels.write(
      '  <Relationship Id="rId1" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" '
      'Target="../slideLayouts/slideLayout1.xml"/>\n',
    );
    for (int i = 0; i < slide.elements.length; i++) {
      final el = slide.elements[i];
      final image = imagePaths[el.imagePath];
      if (image != null) {
        rels.write(
          '  <Relationship Id="${_assetRelId(i)}" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
          'Target="../media/${image.split('/').last}"/>\n',
        );
        continue;
      }
      final medium = mediaPaths[el.mediaPath];
      if (medium != null) {
        final kind = el.type == SlideElementType.video ? 'video' : 'audio';
        rels.write(
          '  <Relationship Id="${_assetRelId(i)}" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/$kind" '
          'Target="../media/${medium.split('/').last}"/>\n',
        );
      }
    }
    rels.write('</Relationships>');
    return rels.toString();
  }

  /// Stores presentation-wide appearance metadata that has no exact OOXML
  /// counterpart in this writer (theme name, accent colours, slide background
  /// and background-graphics visibility).
  String _buildDeckData(Presentation presentation) {
    final data = <String, Object?>{
      'themeName': presentation.themeName,
      'themePrimary': presentation.themePrimary.toARGB32(),
      'themeSecondary': presentation.themeSecondary.toARGB32(),
      'themeFont': presentation.themeFont,
      'slideBackground': presentation.slideBackground.toARGB32(),
      'hideBackgroundGraphics': presentation.hideBackgroundGraphics,
      'isMarkedFinal': presentation.isMarkedFinal,
    };
    final encoded = base64Encode(utf8.encode(jsonEncode(data)));
    return '''  <p:extLst>
    <p:ext uri="{7E1E1A47-5C7D-4A33-9F49-6C8A2E5D1B11}">
      <ispc:deckData xmlns:ispc="https://ispc.local/pptx">$encoded</ispc:deckData>
    </p:ext>
  </p:extLst>
''';
  }

  String _buildSlide(
    Slide slide, {
    required Map<String, String> imagePaths,
    required Map<String, String> mediaPaths,
  }) {
    final spTree = StringBuffer();
    int spId = 2;

    for (int i = 0; i < slide.elements.length; i++) {
      final el = slide.elements[i];
      if (el.type == SlideElementType.text) {
        spTree.write(_buildTextBox(el, spId++));
      } else if (el.type == SlideElementType.shape) {
        spTree.write(_buildShape(el, spId++));
      } else {
        final image = imagePaths[el.imagePath];
        if (image != null) {
          spTree.write(_buildPicture(el, spId++, _assetRelId(i)));
        }
      }
    }

    // Notes
    String notesXml = '';
    if (slide.notes.isNotEmpty) {
      notesXml = _buildNotes(slide.notes);
    }

    final transitionXml = _buildTransition(slide);
    final slideDataXml = _buildSlideData(
      slide,
      imagePaths: imagePaths,
      mediaPaths: mediaPaths,
    );

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sld xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
       xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
       xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
       xmlns:ispc="https://ispc.local/pptx">
  <p:cSld>
    <p:spTree>
      <p:nvGrpSpPr>
        <p:cNvPr id="1" name=""/>
        <p:cNvGrpSpPr/>
        <p:nvPr/>
      </p:nvGrpSpPr>
      <p:grpSpPr>
        <a:xfrm>
          <a:off x="0" y="0"/>
          <a:ext cx="$_slideWidthEmu" cy="$_slideHeightEmu"/>
          <a:chOff x="0" y="0"/>
          <a:chExt cx="$_slideWidthEmu" cy="$_slideHeightEmu"/>
        </a:xfrm>
      </p:grpSpPr>
$spTree    </p:spTree>
  </p:cSld>
  <p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
$transitionXml$slideDataXml$notesXml</p:sld>''';
  }

  /// Stores the full app model alongside the normal drawing shapes. Standard
  /// OOXML cannot represent every object type or object animations this editor
  /// supports, so the exact element data (including stable ids) and the ordered
  /// animation sequence are embedded as base64 JSON. PowerPoint ignores the
  /// custom extension; this app reads it back losslessly.
  String _buildSlideData(
    Slide slide, {
    required Map<String, String> imagePaths,
    required Map<String, String> mediaPaths,
  }) {
    final elements = slide.elements.map((element) {
      final json = element.toJson();
      final image = imagePaths[element.imagePath];
      if (image != null) json['embeddedImagePath'] = image;
      final medium = mediaPaths[element.mediaPath];
      if (medium != null) json['embeddedMediaPath'] = medium;
      return json;
    }).toList();

    final data = <String, Object?>{
      'slideId': slide.id,
      'layout': slide.layout.name,
      'backgroundColor': slide.backgroundColor?.toARGB32(),
      'isHidden': slide.isHidden,
      'rehearsedDurationMs': slide.rehearsedDurationMs,
      'recording': slide.recording?.toJson(),
      'comments': slide.comments
          .map(
            (comment) => <String, Object?>{
              'id': comment.id,
              'author': comment.author,
              'message': comment.message,
              'createdAt': comment.createdAt.toIso8601String(),
            },
          )
          .toList(),
      'inkStrokes': slide.inkStrokes.map((stroke) => stroke.toJson()).toList(),
      'elements': elements,
      'animations': slide.animations
          .map(
            (animation) => <String, Object?>{
              'id': animation.id,
              'elementId': animation.elementId,
              'type': animation.type.name,
              'option': animation.option,
              'start': animation.start.name,
              'durationMs': animation.durationMs,
              'delayMs': animation.delayMs,
              'triggerElementId': animation.triggerElementId,
            },
          )
          .toList(),
    };
    final encoded = base64Encode(utf8.encode(jsonEncode(data)));

    return '''  <p:extLst>
    <p:ext uri="{7E1E1A47-5C7D-4A33-9F49-6C8A2E5D1B10}">
      <ispc:slideData xmlns:ispc="https://ispc.local/pptx">$encoded</ispc:slideData>
    </p:ext>
  </p:extLst>
''';
  }

  /// Serializes the slide transition and advance settings.
  ///
  /// Standard PowerPoint transitions use their OOXML elements. Morph and
  /// Shape are newer effects: Morph uses the Office 2016 `p159:morph` element,
  /// Shape falls back to the standard `p:circle` element. The exact app-level
  /// effect, duration, option and sound are also stored in the `ispc:*`
  /// attributes so this application can round-trip them precisely.
  String _buildTransition(Slide slide) {
    final t = slide.transition;
    final hasEffect = t.type != SlideTransitionType.none;
    final hasCustomTiming =
        !t.advanceOnClick ||
        t.advanceAfter ||
        t.durationMs != 700 ||
        t.sound.isNotEmpty;
    // A slide without an effect can still auto-advance or carry a sound, so
    // keep an empty <p:transition> for those settings.
    if (!hasEffect && !hasCustomTiming) return '';

    final option = t.option.isNotEmpty ? t.option : t.type.defaultOption;
    final effect = hasEffect ? _transitionEffect(t.type, option) : '';
    if (hasEffect && effect.isEmpty) return '';

    final speed = t.durationMs <= 500
        ? 'fast'
        : (t.durationMs >= 1500 ? 'slow' : 'med');
    final advTm = t.advanceAfter ? ' advTm="${t.advanceAfterMs}"' : '';
    final afterMsAttr = (t.advanceAfter || t.advanceAfterMs != 5000)
        ? ' ispc:afterMs="${t.advanceAfterMs}"'
        : '';
    final optionAttr = t.option.isNotEmpty
        ? ' ispc:option="${_escapeXml(t.option)}"'
        : '';
    final soundAttr = t.sound.isNotEmpty
        ? ' ispc:sound="${_escapeXml(t.sound)}"'
        : '';
    final effectXml = effect.isEmpty ? '' : '\n    $effect\n  ';

    return '''  <p:transition spd="$speed" advClick="${t.advanceOnClick ? 1 : 0}"$advTm
                p14:dur="${t.durationMs}"
                ispc:type="${t.type.name}"$afterMsAttr$optionAttr$soundAttr
                xmlns:p14="http://schemas.microsoft.com/office/powerpoint/2010/main"
                xmlns:p159="http://schemas.microsoft.com/office/powerpoint/2015/09/main"
                xmlns:ispc="https://ispc.local/pptx">$effectXml</p:transition>
''';
  }

  String _transitionEffect(SlideTransitionType type, String option) {
    switch (type) {
      case SlideTransitionType.none:
        return '';
      case SlideTransitionType.morph:
        final morphOption = switch (option) {
          'byWord' => 'byWord',
          'byChar' => 'byChar',
          _ => 'byObject',
        };
        return '<p159:morph option="$morphOption"/>';
      case SlideTransitionType.fade:
        return '<p:fade/>';
      case SlideTransitionType.push:
        return '<p:push dir="${_directionAttr(option)}"/>';
      case SlideTransitionType.wipe:
        return '<p:wipe dir="${_directionAttr(option)}"/>';
      case SlideTransitionType.split:
        final orient = option.startsWith('vert') ? 'vert' : 'horz';
        final dir = option.endsWith('In') ? 'in' : 'out';
        return '<p:split orient="$orient" dir="$dir"/>';
      case SlideTransitionType.reveal:
        final dir = option.startsWith('l') ? 'l' : 'r';
        final thruBlk = option.endsWith('Black') ? '1' : '0';
        return '<p14:reveal dir="$dir" thruBlk="$thruBlk"/>';
      case SlideTransitionType.randomBars:
        final dir = option == 'vert' ? 'vert' : 'horz';
        return '<p:randomBar dir="$dir"/>';
      case SlideTransitionType.shape:
        return '<p:circle/>';
      case SlideTransitionType.uncover:
        return '<p:uncover dir="${_directionAttr(option)}"/>';
      case SlideTransitionType.cover:
        return '<p:cover dir="${_directionAttr(option)}"/>';
      case SlideTransitionType.cut:
        return '<p:cut/>';
      case SlideTransitionType.dissolve:
        return '<p:dissolve/>';
    }
  }

  static String _directionAttr(String option) => switch (option) {
    'l' => 'l',
    'r' => 'r',
    't' => 'u',
    'b' => 'd',
    _ => 'r',
  };

  String _buildPicture(SlideElement el, int spId, String relId) {
    final x = _toEmuX(el.x);
    final y = _toEmuY(el.y);
    final cx = _toEmuX(el.width);
    final cy = _toEmuY(el.height);
    final rot = el.rotation != 0
        ? ' rot="${(el.rotation * 60000).round()}"'
        : '';

    return '''      <p:pic>
         <p:nvPicPr>
           <p:cNvPr id="$spId" name="Picture $spId" ispc:id="${_escapeXml(el.id)}"/>
           <p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr>
           <p:nvPr/>
         </p:nvPicPr>
         <p:blipFill>
           <a:blip r:embed="$relId"/>
           <a:stretch><a:fillRect/></a:stretch>
         </p:blipFill>
         <p:spPr>
           <a:xfrm$rot>
             <a:off x="$x" y="$y"/>
             <a:ext cx="$cx" cy="$cy"/>
           </a:xfrm>
           <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
         </p:spPr>
       </p:pic>
''';
  }

  String _buildTextBox(SlideElement el, int spId) {
    final x = _toEmuX(el.x);
    final y = _toEmuY(el.y);
    final cx = _toEmuX(el.width);
    final cy = _toEmuY(el.height);
    final rot = el.rotation != 0
        ? ' rot="${(el.rotation * 60000).round()}"'
        : '';
    final sz = (el.fontSize * 100).round(); // half-points in OOXML hundredths
    final colorHex = _colorHex(el.fontColor);
    final alignAttr = _alignAttr(el.alignment);
    final bold = el.isBold ? 'b="1"' : 'b="0"';
    final italic = el.isItalic ? 'i="1"' : '';
    final underline = el.isUnderline ? 'u="sng"' : '';
    final strike = el.isStrikethrough ? 'strike="sngStrike"' : '';

    final displayText = el.isPlaceholder && el.text.isEmpty
        ? el.placeholderHint
        : el.text;

    return '''      <p:sp>
        <p:nvSpPr>
          <p:cNvPr id="$spId" name="TextBox $spId" ispc:id="${_escapeXml(el.id)}"/>
          <p:cNvSpPr txBox="1"><a:spLocks noGrp="1"/></p:cNvSpPr>
          <p:nvPr/>
        </p:nvSpPr>
        <p:spPr>
          <a:xfrm$rot>
            <a:off x="$x" y="$y"/>
            <a:ext cx="$cx" cy="$cy"/>
          </a:xfrm>
          <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
          <a:noFill/>
        </p:spPr>
        <p:txBody>
          <a:bodyPr wrap="square" rtlCol="0"/>
          <a:lstStyle/>
          <a:p>
            <a:pPr algn="$alignAttr"/>
            <a:r>
              <a:rPr lang="en-US" sz="$sz" $bold $italic $underline $strike dirty="0">
                <a:solidFill><a:srgbClr val="$colorHex"/></a:solidFill>
                <a:latin typeface="${el.fontFamily}"/>
              </a:rPr>
              <a:t>${_escapeXml(displayText)}</a:t>
            </a:r>
          </a:p>
        </p:txBody>
      </p:sp>
''';
  }

  String _buildShape(SlideElement el, int spId) {
    final x = _toEmuX(el.x);
    final y = _toEmuY(el.y);
    final cx = _toEmuX(el.width);
    final cy = _toEmuY(el.height);
    final rot = el.rotation != 0
        ? ' rot="${(el.rotation * 60000).round()}"'
        : '';

    return '''      <p:sp>
        <p:nvSpPr>
          <p:cNvPr id="$spId" name="Shape $spId" ispc:id="${_escapeXml(el.id)}"/>
          <p:cNvSpPr/>
          <p:nvPr/>
        </p:nvSpPr>
        <p:spPr>
          <a:xfrm$rot>
            <a:off x="$x" y="$y"/>
            <a:ext cx="$cx" cy="$cy"/>
          </a:xfrm>
          <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
          <a:solidFill><a:srgbClr val="4472C4"/></a:solidFill>
          <a:ln><a:solidFill><a:srgbClr val="2E4089"/></a:solidFill></a:ln>
        </p:spPr>
        <p:txBody>
          <a:bodyPr/>
          <a:lstStyle/>
          <a:p><a:r><a:rPr lang="en-US" dirty="0"/><a:t>${_escapeXml(el.text)}</a:t></a:r></a:p>
        </p:txBody>
      </p:sp>
''';
  }

  String _buildNotes(String notes) {
    return '''  <p:notes>
    <p:cSld>
      <p:spTree>
        <p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>
        <p:grpSpPr/>
        <p:sp>
          <p:nvSpPr>
            <p:cNvPr id="2" name="Notes"/>
            <p:cNvSpPr><a:spLocks noGrp="1"/></p:cNvSpPr>
            <p:nvPr><p:ph type="body" idx="1"/></p:nvPr>
          </p:nvSpPr>
          <p:spPr/>
          <p:txBody>
            <a:bodyPr/>
            <a:lstStyle/>
            <a:p><a:r><a:rPr lang="en-US" dirty="0"/><a:t>${_escapeXml(notes)}</a:t></a:r></a:p>
          </p:txBody>
        </p:sp>
      </p:spTree>
    </p:cSld>
  </p:notes>
''';
  }

  String _buildTheme() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="Office Theme">
  <a:themeElements>
    <a:clrScheme name="Office">
      <a:dk1><a:srgbClr val="000000"/></a:dk1>
      <a:lt1><a:srgbClr val="FFFFFF"/></a:lt1>
      <a:dk2><a:srgbClr val="1F3864"/></a:dk2>
      <a:lt2><a:srgbClr val="E7E6E6"/></a:lt2>
      <a:accent1><a:srgbClr val="4472C4"/></a:accent1>
      <a:accent2><a:srgbClr val="ED7D31"/></a:accent2>
      <a:accent3><a:srgbClr val="A9D18E"/></a:accent3>
      <a:accent4><a:srgbClr val="FFC000"/></a:accent4>
      <a:accent5><a:srgbClr val="5B9BD5"/></a:accent5>
      <a:accent6><a:srgbClr val="70AD47"/></a:accent6>
      <a:hlink><a:srgbClr val="0563C1"/></a:hlink>
      <a:folHlink><a:srgbClr val="954F72"/></a:folHlink>
    </a:clrScheme>
    <a:fontScheme name="Office">
      <a:majorFont>
        <a:latin typeface="Calibri Light"/>
        <a:ea typeface=""/>
        <a:cs typeface=""/>
      </a:majorFont>
      <a:minorFont>
        <a:latin typeface="Calibri"/>
        <a:ea typeface=""/>
        <a:cs typeface=""/>
      </a:minorFont>
    </a:fontScheme>
    <a:fmtScheme name="Office">
      <a:fillStyleLst>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
      </a:fillStyleLst>
      <a:lnStyleLst>
        <a:ln w="6350" cap="flat" cmpd="sng" algn="ctr"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>
        <a:ln w="12700" cap="flat" cmpd="sng" algn="ctr"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>
        <a:ln w="19050" cap="flat" cmpd="sng" algn="ctr"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>
      </a:lnStyleLst>
      <a:effectStyleLst>
        <a:effectStyle><a:effectLst/></a:effectStyle>
        <a:effectStyle><a:effectLst/></a:effectStyle>
        <a:effectStyle><a:effectLst><a:outerShdw blurRad="40000" dist="23000" dir="5400000" rotWithShape="0"><a:srgbClr val="000000"><a:alpha val="35000"/></a:srgbClr></a:outerShdw></a:effectLst></a:effectStyle>
      </a:effectStyleLst>
      <a:bgFillStyleLst>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
      </a:bgFillStyleLst>
    </a:fmtScheme>
  </a:themeElements>
</a:theme>''';
  }

  String _buildSlideMaster() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldMaster xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
             xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
             xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">
  <p:cSld>
    <p:bg><p:bgRef idx="1001"><a:schemeClr val="bg1"/></p:bgRef></p:bg>
    <p:spTree>
      <p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>
      <p:grpSpPr>
        <a:xfrm>
          <a:off x="0" y="0"/>
          <a:ext cx="9144000" cy="6858000"/>
          <a:chOff x="0" y="0"/>
          <a:chExt cx="9144000" cy="6858000"/>
        </a:xfrm>
      </p:grpSpPr>
    </p:spTree>
  </p:cSld>
  <p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" hlink="hlink" folHlink="folHlink"/>
  <p:sldLayoutIdLst>
    <p:sldLayoutId id="2147483649" r:id="rId1"/>
  </p:sldLayoutIdLst>
  <p:txStyles>
    <p:titleStyle>
      <a:lvl1pPr algn="ctr"><a:defRPr sz="4400" kern="1200"><a:solidFill><a:schemeClr val="tx1"/></a:solidFill><a:latin typeface="+mj-lt"/></a:defRPr></a:lvl1pPr>
    </p:titleStyle>
    <p:bodyStyle>
      <a:lvl1pPr marL="342900" indent="-342900"><a:buFont typeface="Arial" charset="0"/><a:buChar char="•"/><a:defRPr sz="2800"><a:solidFill><a:schemeClr val="tx1"/></a:solidFill><a:latin typeface="+mn-lt"/></a:defRPr></a:lvl1pPr>
    </p:bodyStyle>
    <p:otherStyle>
      <a:defPPr><a:defRPr lang="en-US"/></a:defPPr>
    </p:otherStyle>
  </p:txStyles>
</p:sldMaster>''';
  }

  String _buildSlideLayout() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sldLayout xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
             xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
             xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
             type="title" preserve="1">
  <p:cSld name="Title Slide">
    <p:spTree>
      <p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>
      <p:grpSpPr>
        <a:xfrm>
          <a:off x="0" y="0"/>
          <a:ext cx="9144000" cy="6858000"/>
          <a:chOff x="0" y="0"/>
          <a:chExt cx="9144000" cy="6858000"/>
        </a:xfrm>
      </p:grpSpPr>
    </p:spTree>
  </p:cSld>
  <p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
</p:sldLayout>''';
  }

  static String _escapeXml(String s) {
    return s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }
}

// Expose a convenience function
Future<List<int>> writePptx(Presentation presentation) {
  return PptxWriter().generatePptxBytes(presentation);
}
