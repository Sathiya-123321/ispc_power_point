// ignore_for_file: avoid_print
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:archive/archive.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';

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

    void addPart(String path, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    // ── [Content_Types].xml ──────────────────────────────────────────────────
    final contentTypes = StringBuffer();
    contentTypes.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n');
    contentTypes.write('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\n');
    contentTypes.write('  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\n');
    contentTypes.write('  <Default Extension="xml" ContentType="application/xml"/>\n');
    contentTypes.write('  <Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>\n');
    contentTypes.write('  <Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>\n');
    contentTypes.write('  <Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>\n');
    contentTypes.write('  <Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>\n');
    for (int i = 0; i < presentation.slides.length; i++) {
      contentTypes.write('  <Override PartName="/ppt/slides/slide${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>\n');
    }
    contentTypes.write('</Types>');
    addPart('[Content_Types].xml', contentTypes.toString());

    // ── _rels/.rels ──────────────────────────────────────────────────────────
    addPart('_rels/.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>
</Relationships>''');

    // ── ppt/_rels/presentation.xml.rels ─────────────────────────────────────
    final presRels = StringBuffer();
    presRels.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n');
    presRels.write('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\n');
    presRels.write('  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>\n');
    presRels.write('  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="theme/theme1.xml"/>\n');
    for (int i = 0; i < presentation.slides.length; i++) {
      presRels.write('  <Relationship Id="rId${i + 10}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide${i + 1}.xml"/>\n');
    }
    presRels.write('</Relationships>');
    addPart('ppt/_rels/presentation.xml.rels', presRels.toString());

    // ── ppt/presentation.xml ─────────────────────────────────────────────────
    final slideIdList = StringBuffer();
    for (int i = 0; i < presentation.slides.length; i++) {
      slideIdList.write('    <p:sldId id="${256 + i}" r:id="rId${i + 10}"/>\n');
    }
    addPart('ppt/presentation.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:presentation xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
               xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
               xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
               saveSubsetFonts="1">
  <p:sldMasterIdLst>
    <p:sldMasterId id="2147483648" r:id="rId1"/>
  </p:sldMasterIdLst>
  <p:sldIdLst>
$slideIdList  </p:sldIdLst>
  <p:sldSz cx="$_slideWidthEmu" cy="$_slideHeightEmu" type="screen4x3"/>
  <p:notesSz cx="6858000" cy="9144000"/>
</p:presentation>''');

    // ── ppt/theme/theme1.xml ─────────────────────────────────────────────────
    addPart('ppt/theme/theme1.xml', _buildTheme());

    // ── ppt/slideMasters/_rels/slideMaster1.xml.rels ─────────────────────────
    addPart('ppt/slideMasters/_rels/slideMaster1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/>
</Relationships>''');

    // ── ppt/slideMasters/slideMaster1.xml ────────────────────────────────────
    addPart('ppt/slideMasters/slideMaster1.xml', _buildSlideMaster());

    // ── ppt/slideLayouts/_rels/slideLayout1.xml.rels ──────────────────────────
    addPart('ppt/slideLayouts/_rels/slideLayout1.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/>
</Relationships>''');

    // ── ppt/slideLayouts/slideLayout1.xml ─────────────────────────────────────
    addPart('ppt/slideLayouts/slideLayout1.xml', _buildSlideLayout());

    // ── Slides ────────────────────────────────────────────────────────────────
    for (int i = 0; i < presentation.slides.length; i++) {
      final slide = presentation.slides[i];
      final slideXml = _buildSlide(slide);
      addPart('ppt/slides/slide${i + 1}.xml', slideXml);

      // slide rels
      addPart('ppt/slides/_rels/slide${i + 1}.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>
</Relationships>''');
    }

    final encoder = ZipEncoder();
    final zipBytes = encoder.encode(archive);
    return zipBytes;
  }

  String _buildSlide(Slide slide) {
    final spTree = StringBuffer();
    int spId = 2;

    for (final el in slide.elements) {
      if (el.type == SlideElementType.text) {
        spTree.write(_buildTextBox(el, spId++));
      } else if (el.type == SlideElementType.shape) {
        spTree.write(_buildShape(el, spId++));
      }
    }

    // Notes
    String notesXml = '';
    if (slide.notes.isNotEmpty) {
      notesXml = _buildNotes(slide.notes);
    }

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sld xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"
       xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
       xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">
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
$notesXml</p:sld>''';
  }

  String _buildTextBox(SlideElement el, int spId) {
    final x = _toEmuX(el.x);
    final y = _toEmuY(el.y);
    final cx = _toEmuX(el.width);
    final cy = _toEmuY(el.height);
    final rot = el.rotation != 0 ? ' rot="${(el.rotation * 60000).round()}"' : '';
    final sz = (el.fontSize * 100).round(); // half-points in OOXML hundredths
    final colorHex = _colorHex(el.fontColor);
    final alignAttr = _alignAttr(el.alignment);
    final bold = el.isBold ? 'b="1"' : 'b="0"';
    final italic = el.isItalic ? 'i="1"' : '';
    final underline = el.isUnderline ? 'u="sng"' : '';
    final strike = el.isStrikethrough ? 'strike="sngStrike"' : '';

    final displayText = el.isPlaceholder && el.text.isEmpty ? el.placeholderHint : el.text;

    return '''      <p:sp>
        <p:nvSpPr>
          <p:cNvPr id="$spId" name="TextBox $spId"/>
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
    final rot = el.rotation != 0 ? ' rot="${(el.rotation * 60000).round()}"' : '';

    return '''      <p:sp>
        <p:nvSpPr>
          <p:cNvPr id="$spId" name="Shape $spId"/>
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
