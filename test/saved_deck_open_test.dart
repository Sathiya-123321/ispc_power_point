import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:ispc_power_point/data/local/local_database.dart';
import 'package:ispc_power_point/data/models/animation_effect.dart';
import 'package:ispc_power_point/data/models/comment.dart';
import 'package:ispc_power_point/data/models/ink_stroke.dart';
import 'package:ispc_power_point/data/models/presentation.dart';
import 'package:ispc_power_point/data/models/slide.dart';
import 'package:ispc_power_point/data/models/slide_element.dart';
import 'package:ispc_power_point/data/models/slide_recording.dart';
import 'package:ispc_power_point/data/models/transition_effect.dart';
import 'package:ispc_power_point/services/document_service.dart';
import 'package:ispc_power_point/services/pptx/pptx_reader.dart';
import 'package:ispc_power_point/services/pptx/pptx_writer.dart';

// A valid 1x1 PNG so restored image files are real decodable images.
final Uint8List _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

Future<Presentation> _buildRichPresentation({
  required String imagePath,
  required String mediaPath,
}) async {
  const table = SlideElement(
    id: 'el-table',
    type: SlideElementType.table,
    x: 60,
    y: 300,
    width: 430,
    height: 170,
    rows: 2,
    columns: 2,
    tableStyle: 'orange',
    cellTexts: [
      ['Region', 'Sales'],
      ['North', '120'],
    ],
    cellFillColors: [
      [0, 0],
      [0xFFD9E2F3, 0],
    ],
    cellTextColors: [
      [0, 0],
      [0xFFC43E1C, 0],
    ],
    cellFontSizes: [
      [18, 0],
      [0, 14],
    ],
    cellAlignments: [
      ['left', 'center'],
      ['', 'right'],
    ],
    tableColumnWeights: [1.6, 0.8],
    tableRowWeights: [1.4, 0.9],
  );

  return Presentation(
    id: 'rich-deck',
    title: 'Rich Deck',
    themeName: 'Custom',
    themePrimary: const Color(0xFF123456),
    themeSecondary: const Color(0xFFABCDEF),
    themeFont: 'Georgia',
    slideBackground: const Color(0xFFF0F4F8),
    hideBackgroundGraphics: true,
    isMarkedFinal: true,
    slides: [
      Slide(
        id: 'rich-slide-1',
        index: 0,
        layout: SlideLayoutType.titleSlide,
        backgroundColor: const Color(0xFFF4F7FB),
        notes: 'Speaker notes with details',
        transition: const TransitionEffect(
          type: SlideTransitionType.morph,
          option: 'byWord',
          durationMs: 850,
          advanceOnClick: false,
          advanceAfter: true,
          advanceAfterMs: 3200,
          sound: 'Click',
        ),
        animations: const [
          AnimationEffect(
            id: 'anim-1',
            elementId: 'el-text',
            type: AnimationType.flyIn,
            option: 'fromLeft',
            start: AnimationStart.afterPrevious,
            durationMs: 900,
            delayMs: 150,
            triggerElementId: 'el-shape',
          ),
        ],
        isHidden: true,
        rehearsedDurationMs: 4500,
        recording: SlideRecording(
          audioClips: [
            RecordedMediaClip(
              bytes: Uint8List.fromList([1, 2, 3, 4, 5, 6]),
              extension: 'm4a',
              durationMs: 2100,
              offsetMs: 50,
            ),
          ],
          webcamClips: const [],
          durationMs: 4500,
          recordedAt: DateTime(2026, 12, 1, 9, 15, 30),
        ),
        comments: [
          Comment(
            id: 'comment-1',
            author: 'Reviewer',
            message: 'Check the revenue figure',
            createdAt: DateTime(2026, 12, 2, 11, 45),
          ),
        ],
        inkStrokes: const [
          InkStroke(
            points: [Offset(20, 30), Offset(140, 160), Offset(210, 120)],
            color: 0xFF2196F3,
            width: 4.5,
            isHighlighter: true,
          ),
        ],
        elements: [
          const SlideElement(
            id: 'el-text',
            type: SlideElementType.text,
            x: 35,
            y: 32,
            width: 410,
            height: 96,
            rotation: 12,
            text: 'Quarterly Results',
            fontFamily: 'Georgia',
            fontSize: 31.5,
            isBold: true,
            isItalic: true,
            isUnderline: true,
            isStrikethrough: true,
            hasShadow: true,
            letterSpacing: 1.4,
            fontColor: Color(0xFFAA2233),
            alignment: TextAlign.center,
            isBullet: true,
            isNumbered: true,
            lineSpacing: 1.6,
            isPlaceholder: true,
            placeholderHint: 'Title',
            isVerticalText: true,
            linkUrl: 'https://example.com/report',
            actionType: 'url',
            zoomTargetSlide: 1,
            groupId: 'grp-a',
            fillColor: Color(0x55224488),
            outlineColor: Color(0xFF112233),
            effectStyle: 'glow',
            verticalAlignment: 'bottom',
            textColumns: 2,
          ),
          const SlideElement(
            id: 'el-shape',
            type: SlideElementType.shape,
            x: 480,
            y: 50,
            width: 220,
            height: 120,
            rotation: 45,
            text: 'Shape label',
            fillColor: Color(0x80FF8800),
            outlineColor: Color(0xFF884400),
            effectStyle: 'shadow',
            linkUrl: '',
            actionType: 'next',
          ),
          SlideElement(
            id: 'el-image',
            type: SlideElementType.image,
            x: 480,
            y: 200,
            width: 240,
            height: 160,
            rotation: 5,
            imagePath: imagePath,
          ),
          table,
          const SlideElement(
            id: 'el-chart',
            type: SlideElementType.chart,
            x: 60,
            y: 110,
            width: 300,
            height: 160,
            chartLabels: ['Q1', 'Q2', 'Q3'],
            chartValues: [12.5, 18, 22.25],
          ),
          const SlideElement(
            id: 'el-smartart',
            type: SlideElementType.smartart,
            x: 330,
            y: 110,
            width: 320,
            height: 110,
            smartArtSteps: ['Plan', 'Build', 'Ship'],
          ),
          const SlideElement(
            id: 'el-icon',
            type: SlideElementType.icon,
            x: 650,
            y: 360,
            width: 70,
            height: 70,
            iconName: 'star',
            fillColor: Color(0xFFFFCC00),
          ),
          SlideElement(
            id: 'el-audio',
            type: SlideElementType.audio,
            x: 40,
            y: 500,
            width: 90,
            height: 60,
            mediaPath: mediaPath,
          ),
          const SlideElement(
            id: 'el-zoom',
            type: SlideElementType.zoom,
            x: 600,
            y: 500,
            width: 150,
            height: 80,
            zoomTargetSlide: 1,
          ),
        ],
      ),
      const Slide(
        id: 'rich-slide-2',
        index: 1,
        layout: SlideLayoutType.blank,
        backgroundColor: Color(0xFF223344),
        elements: [
          SlideElement(
            id: 'second-text',
            type: SlideElementType.text,
            x: 80,
            y: 80,
            width: 500,
            height: 90,
            text: 'Second slide',
            fontSize: 28,
            isBold: true,
          ),
        ],
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory hiveDir;

  setUpAll(() async {
    hiveDir = await Directory.systemTemp.createTemp('ispc_deck_hive_');
    Hive.init(hiveDir.path);
  });

  setUp(() async {
    await LocalDeckStorage.init();
    await LocalDeckStorage.clearAllDecks();
  });

  tearDownAll(() async {
    await Hive.close();
    try {
      await hiveDir.delete(recursive: true);
    } catch (_) {}
  });

  test('full saved deck reopens with content, formatting and assets', () async {
    final assetsDir = await Directory.systemTemp.createTemp('ispc_assets_test_');
    addTearDown(() async {
      try {
        await assetsDir.delete(recursive: true);
      } catch (_) {}
    });
    final sourceDir = await Directory.systemTemp.createTemp('ispc_source_test_');
    addTearDown(() async {
      try {
        await sourceDir.delete(recursive: true);
      } catch (_) {}
    });

    final sourceImage = File(
      '${sourceDir.path}${Platform.pathSeparator}photo.png',
    );
    await sourceImage.writeAsBytes(_onePixelPng, flush: true);
    final sourceAudio = File(
      '${sourceDir.path}${Platform.pathSeparator}clip.m4a',
    );
    final audioBytes = [10, 20, 30, 40, 50, 60, 70];
    await sourceAudio.writeAsBytes(audioBytes, flush: true);

    final original = await _buildRichPresentation(
      imagePath: sourceImage.path,
      mediaPath: sourceAudio.path,
    );

    final bytes = await writePptx(original);

    // Delete the original local asset paths before opening to prove the
    // presentation restores media from the embedded pptx package.
    await sourceImage.delete();
    await sourceAudio.delete();

    final reopened = await PptxReader(
      assetDirectory: assetsDir,
    ).readPptxBytes(bytes, title: 'Rich Deck');

    expect(reopened.title, 'Rich Deck');
    expect(reopened.themeName, 'Custom');
    expect(reopened.themePrimary, const Color(0xFF123456));
    expect(reopened.themeSecondary, const Color(0xFFABCDEF));
    expect(reopened.themeFont, 'Georgia');
    expect(reopened.slideBackground, const Color(0xFFF0F4F8));
    expect(reopened.hideBackgroundGraphics, isTrue);
    expect(reopened.isMarkedFinal, isTrue);

    expect(reopened.slides, hasLength(2));
    final first = reopened.slides[0];
    expect(first.id, 'rich-slide-1');
    expect(first.layout, SlideLayoutType.titleSlide);
    expect(first.backgroundColor, const Color(0xFFF4F7FB));
    expect(first.notes, 'Speaker notes with details');
    expect(first.isHidden, isTrue);
    expect(first.rehearsedDurationMs, 4500);
    expect(first.transition.type, SlideTransitionType.morph);
    expect(first.transition.option, 'byWord');
    expect(first.transition.durationMs, 850);
    expect(first.transition.advanceOnClick, isFalse);
    expect(first.transition.advanceAfter, isTrue);
    expect(first.transition.advanceAfterMs, 3200);
    expect(first.transition.sound, 'Click');

    expect(first.animations, hasLength(1));
    expect(first.animations.single.id, 'anim-1');
    expect(first.animations.single.elementId, 'el-text');
    expect(first.animations.single.type, AnimationType.flyIn);
    expect(first.animations.single.option, 'fromLeft');
    expect(first.animations.single.start, AnimationStart.afterPrevious);
    expect(first.animations.single.durationMs, 900);
    expect(first.animations.single.delayMs, 150);
    expect(first.animations.single.triggerElementId, 'el-shape');

    expect(first.recording, isNotNull);
    expect(first.recording!.audioClips.single.bytes, [1, 2, 3, 4, 5, 6]);
    expect(first.recording!.audioClips.single.durationMs, 2100);
    expect(first.recording!.recordedAt, DateTime(2026, 12, 1, 9, 15, 30));

    expect(first.comments, hasLength(1));
    expect(first.comments.single.id, 'comment-1');
    expect(first.comments.single.author, 'Reviewer');
    expect(first.comments.single.message, 'Check the revenue figure');
    expect(first.comments.single.createdAt, DateTime(2026, 12, 2, 11, 45));

    expect(first.inkStrokes, hasLength(1));
    expect(first.inkStrokes.single.points, hasLength(3));
    expect(first.inkStrokes.single.points.last, const Offset(210, 120));
    expect(first.inkStrokes.single.color, 0xFF2196F3);
    expect(first.inkStrokes.single.width, 4.5);
    expect(first.inkStrokes.single.isHighlighter, isTrue);

    expect(first.elements.map((e) => e.id), [
      'el-text',
      'el-shape',
      'el-image',
      'el-table',
      'el-chart',
      'el-smartart',
      'el-icon',
      'el-audio',
      'el-zoom',
    ]);

    final text = first.elements[0];
    expect(text.type, SlideElementType.text);
    expect(text.x, 35);
    expect(text.y, 32);
    expect(text.width, 410);
    expect(text.height, 96);
    expect(text.rotation, 12);
    expect(text.text, 'Quarterly Results');
    expect(text.fontFamily, 'Georgia');
    expect(text.fontSize, 31.5);
    expect(text.isBold, isTrue);
    expect(text.isItalic, isTrue);
    expect(text.isUnderline, isTrue);
    expect(text.isStrikethrough, isTrue);
    expect(text.hasShadow, isTrue);
    expect(text.letterSpacing, 1.4);
    expect(text.fontColor, const Color(0xFFAA2233));
    expect(text.alignment, TextAlign.center);
    expect(text.isBullet, isTrue);
    expect(text.isNumbered, isTrue);
    expect(text.lineSpacing, 1.6);
    expect(text.isPlaceholder, isTrue);
    expect(text.placeholderHint, 'Title');
    expect(text.isVerticalText, isTrue);
    expect(text.linkUrl, 'https://example.com/report');
    expect(text.actionType, 'url');
    expect(text.zoomTargetSlide, 1);
    expect(text.groupId, 'grp-a');
    expect(text.fillColor, const Color(0x55224488));
    expect(text.outlineColor, const Color(0xFF112233));
    expect(text.effectStyle, 'glow');
    expect(text.verticalAlignment, 'bottom');
    expect(text.textColumns, 2);

    final shape = first.elements[1];
    expect(shape.type, SlideElementType.shape);
    expect(shape.rotation, 45);
    expect(shape.text, 'Shape label');
    expect(shape.fillColor, const Color(0x80FF8800));
    expect(shape.outlineColor, const Color(0xFF884400));
    expect(shape.effectStyle, 'shadow');
    expect(shape.actionType, 'next');

    final image = first.elements[2];
    expect(image.type, SlideElementType.image);
    expect(image.imagePath, isNot(sourceImage.path));
    expect(
      image.imagePath.startsWith(assetsDir.path),
      isTrue,
      reason: 'image should be restored inside the writable asset dir',
    );
    expect(File(image.imagePath).existsSync(), isTrue);
    expect(await File(image.imagePath).readAsBytes(), _onePixelPng);
    expect(image.rotation, 5);

    final table = first.elements[3];
    expect(table.type, SlideElementType.table);
    expect(table.rows, 2);
    expect(table.columns, 2);
    expect(table.tableStyle, 'orange');
    expect(table.cellTexts, [
      ['Region', 'Sales'],
      ['North', '120'],
    ]);
    expect(table.cellFillColors[1][0], 0xFFD9E2F3);
    expect(table.cellTextColors[1][0], 0xFFC43E1C);
    expect(table.cellFontSizes[0][0], 18);
    expect(table.cellAlignments[0], ['left', 'center']);
    expect(table.tableColumnWeights, [1.6, 0.8]);
    expect(table.tableRowWeights, [1.4, 0.9]);

    final chart = first.elements[4];
    expect(chart.chartLabels, ['Q1', 'Q2', 'Q3']);
    expect(chart.chartValues, [12.5, 18, 22.25]);

    final smartArt = first.elements[5];
    expect(smartArt.smartArtSteps, ['Plan', 'Build', 'Ship']);

    final icon = first.elements[6];
    expect(icon.iconName, 'star');
    expect(icon.fillColor, const Color(0xFFFFCC00));

    final audio = first.elements[7];
    expect(audio.type, SlideElementType.audio);
    expect(audio.mediaPath.startsWith(assetsDir.path), isTrue);
    expect(File(audio.mediaPath).existsSync(), isTrue);
    expect(await File(audio.mediaPath).readAsBytes(), audioBytes);

    final zoom = first.elements[8];
    expect(zoom.type, SlideElementType.zoom);
    expect(zoom.zoomTargetSlide, 1);

    final second = reopened.slides[1];
    expect(second.id, 'rich-slide-2');
    expect(second.layout, SlideLayoutType.blank);
    expect(second.backgroundColor, const Color(0xFF223344));
    expect(second.elements.single.id, 'second-text');
    expect(second.elements.single.text, 'Second slide');
    expect(second.elements.single.fontSize, 28);
    expect(second.elements.single.isBold, isTrue);
  });

  test('saved record reopens from Recent with identity intact', () async {
    final sourceDir = await Directory.systemTemp.createTemp('ispc_recent_src_');
    addTearDown(() async {
      try {
        await sourceDir.delete(recursive: true);
      } catch (_) {}
    });
    final imageFile = File('${sourceDir.path}${Platform.pathSeparator}pic.png');
    await imageFile.writeAsBytes(_onePixelPng, flush: true);
    final mediaFile = File('${sourceDir.path}${Platform.pathSeparator}a.m4a');
    await mediaFile.writeAsBytes([1, 2, 3], flush: true);

    final original = await _buildRichPresentation(
      imagePath: imageFile.path,
      mediaPath: mediaFile.path,
    );
    final bytes = await writePptx(original);
    final originalBytesCopy = List<int>.from(bytes);

    final deckFile = File(
      '${sourceDir.path}${Platform.pathSeparator}Rich Deck.pptx',
    );
    await deckFile.writeAsBytes(bytes, flush: true);

    await LocalDeckStorage.saveDeckBytes(
      SavedDeckInfo(
        id: 'rich-deck',
        name: 'Rich Deck',
        modified: DateTime(2026, 12, 3, 8, 30),
        slideCount: 2,
        byteSize: bytes.length,
        status: 'Saved locally',
        filePath: deckFile.path,
      ),
      bytes,
    );

    final reopened = await DocumentService.openRecent('rich-deck');
    expect(reopened, isNotNull);
    expect(reopened!.id, 'rich-deck');
    expect(reopened.title, 'Rich Deck');
    expect(reopened.filePath, deckFile.path);
    expect(reopened.lastSavedAt, DateTime(2026, 12, 3, 8, 30));
    expect(reopened.slides, hasLength(2));
    expect(reopened.slides[0].elements, hasLength(9));
    expect(reopened.slides[0].elements[0].fontFamily, 'Georgia');
    expect(reopened.slides[0].elements[0].fontColor, const Color(0xFFAA2233));
    expect(reopened.slides[0].elements[2].imagePath, isNotEmpty);
    expect(File(reopened.slides[0].elements[2].imagePath).existsSync(), isTrue);
    expect(reopened.slides[0].comments.single.message,
        'Check the revenue figure');

    // Opening must never rewrite the user's original saved file.
    expect(await deckFile.readAsBytes(), originalBytesCopy);
  });

  test('legacy Recent record without bytes recovers from file path', () async {
    final sourceDir = await Directory.systemTemp.createTemp('ispc_legacy_');
    addTearDown(() async {
      try {
        await sourceDir.delete(recursive: true);
      } catch (_) {}
    });
    final legacyFile = File(
      '${sourceDir.path}${Platform.pathSeparator}Legacy Deck.pptx',
    );
    final presentation = Presentation(
      id: 'legacy-original',
      title: 'Legacy Deck',
      themeName: 'Berlin',
      themePrimary: const Color(0xFF336699),
      slides: const [
        Slide(
          id: 'legacy-slide',
          index: 0,
          backgroundColor: Color(0xFFFAFAFA),
          elements: [
            SlideElement(
              id: 'legacy-text',
              type: SlideElementType.text,
              x: 40,
              y: 50,
              width: 600,
              height: 90,
              text: 'Recovered content',
              fontFamily: 'Verdana',
              fontSize: 26,
              isBold: true,
              isItalic: true,
              fontColor: Color(0xFF004488),
              alignment: TextAlign.right,
            ),
            SlideElement(
              id: 'legacy-shape',
              type: SlideElementType.shape,
              x: 100,
              y: 200,
              width: 180,
              height: 90,
              fillColor: Color(0xCC00AA66),
              outlineColor: Color(0xFF006644),
            ),
          ],
        ),
      ],
    );
    final bytes = await writePptx(presentation);
    await legacyFile.writeAsBytes(bytes, flush: true);
    final originalBytes = await legacyFile.readAsBytes();

    final box = Hive.box(LocalDeckStorage.boxName);
    await box.put('legacy-key', {
      'title': 'Legacy Deck',
      'path': legacyFile.path,
      'date': '2025-01-02T03:04:05.000',
      'slides': '1',
      'size': '${bytes.length}',
      'extraLegacyField': 'keep-me',
    });

    final listed = LocalDeckStorage.getSavedDecks();
    expect(listed, hasLength(1));
    expect(listed.single.id, 'legacy-key');
    expect(listed.single.name, 'Legacy Deck');
    expect(listed.single.slideCount, 1);
    expect(listed.single.filePath, legacyFile.path);
    expect(listed.single.contentBase64, isEmpty);

    final reopened = await DocumentService.openRecent('legacy-key');
    expect(reopened, isNotNull);
    expect(reopened!.id, 'legacy-key');
    expect(reopened.title, 'Legacy Deck');
    expect(reopened.filePath, legacyFile.path);
    expect(reopened.lastSavedAt, DateTime(2025, 1, 2, 3, 4, 5));
    expect(reopened.themeName, 'Berlin');
    expect(reopened.themePrimary, const Color(0xFF336699));
    expect(reopened.slides, hasLength(1));
    expect(reopened.slides.single.backgroundColor, const Color(0xFFFAFAFA));
    expect(reopened.slides.single.elements, hasLength(2));

    final text = reopened.slides.single.elements[0];
    expect(text.text, 'Recovered content');
    expect(text.fontFamily, 'Verdana');
    expect(text.fontSize, 26);
    expect(text.isBold, isTrue);
    expect(text.isItalic, isTrue);
    expect(text.fontColor, const Color(0xFF004488));
    expect(text.alignment, TextAlign.right);

    final shape = reopened.slides.single.elements[1];
    expect(shape.fillColor, const Color(0xCC00AA66));
    expect(shape.outlineColor, const Color(0xFF006644));

    // Recovered bytes were cached under the same key without discarding
    // legacy metadata, and the original file was not modified.
    expect(await legacyFile.readAsBytes(), originalBytes);
    final updated = box.get('legacy-key') as Map;
    expect(updated['extraLegacyField'], 'keep-me');
    expect(updated['path'], legacyFile.path);
    expect(updated['title'], 'Legacy Deck');
    expect(updated['contentBase64'], isNotEmpty);
    expect(updated['id'], 'legacy-key');
    expect(LocalDeckStorage.getDeckBytes('legacy-key'), bytes);
  });

  test('alias fields, mismatched key/id and base64 normalization', () async {
    final bytes = await writePptx(
      const Presentation(
        id: 'ignored',
        title: 'Alias Deck',
        slides: [
          Slide(
            id: 'alias-slide',
            index: 0,
            elements: [
              SlideElement(
                id: 'alias-text',
                type: SlideElementType.text,
                text: 'Alias content',
              ),
            ],
          ),
        ],
      ),
    );
    final encoded = base64Encode(bytes);
    final messy = 'data:application/vnd.openxmlformats-officedocument.'
        'presentationml.presentation;base64,${encoded.substring(0, 40)}\n'
        '${encoded.substring(40)}   ';

    final box = Hive.box(LocalDeckStorage.boxName);
    await box.put('hive-key', {
      'id': 'map-id',
      'title': 'Alias Deck',
      'modified': '1700000000000',
      'slides': '1',
      'size': '${bytes.length}',
      'filePath': r'C:\decks\alias.pptx',
      'base64': messy,
      'legacyExtra': 42,
    });

    final byMapId = LocalDeckStorage.getSavedDeck('map-id');
    expect(byMapId, isNotNull);
    expect(byMapId!.id, 'map-id');
    expect(byMapId.name, 'Alias Deck');
    expect(byMapId.modified, DateTime.fromMillisecondsSinceEpoch(1700000000000));
    expect(byMapId.byteSize, bytes.length);
    expect(byMapId.slideCount, 1);
    expect(byMapId.filePath, r'C:\decks\alias.pptx');
    expect(byMapId.contentBase64, encoded);

    final byKey = LocalDeckStorage.getSavedDeck('hive-key');
    expect(byKey, isNotNull);
    expect(byKey!.id, 'map-id');
    expect(LocalDeckStorage.getDeckBytes('map-id'), bytes);
    expect(LocalDeckStorage.getDeckFilePaths('map-id'), [r'C:\decks\alias.pptx']);
    expect(LocalDeckStorage.hasCanonicalContent('map-id'), isFalse);

    await LocalDeckStorage.cacheDeckBytes('map-id', bytes);
    expect(box.containsKey('hive-key'), isTrue);
    expect(box.containsKey('map-id'), isFalse);
    expect(LocalDeckStorage.hasCanonicalContent('map-id'), isTrue);
    expect(LocalDeckStorage.getDeckBytes('map-id'), bytes);
    final cached = box.get('hive-key') as Map;
    expect(cached['legacyExtra'], 42);
    expect(cached['filePath'], r'C:\decks\alias.pptx');

    // Saving through the mismatched map id updates the existing key instead of
    // creating a duplicate Recent entry.
    await LocalDeckStorage.saveDeck(
      SavedDeckInfo(
        id: 'map-id',
        name: 'Renamed Deck',
        modified: DateTime(2026, 1, 1),
        slideCount: 1,
        byteSize: bytes.length,
        status: 'Saved locally',
      ),
    );
    expect(box.length, 1);
    expect(box.containsKey('hive-key'), isTrue);
    final saved = box.get('hive-key') as Map;
    expect(saved['name'], 'Renamed Deck');
    expect(saved['contentBase64'], encoded);
  });

  test('corrupt records are tolerated and bad embedded data fails clearly',
      () async {
    final box = Hive.box(LocalDeckStorage.boxName);
    await box.put('not-a-map', 'garbage');
    await box.put('also-bad', {'id': 'also-bad', 'modified': 12});
    await box.put('bad-deck', {
      'id': 'bad-deck',
      'name': 'Broken Deck',
      'contentBase64': base64Encode([1, 2, 3, 4]),
    });

    final decks = LocalDeckStorage.getSavedDecks();
    expect(decks.map((d) => d.id), containsAll(['also-bad', 'bad-deck']));
    expect(LocalDeckStorage.getSavedDeck('missing'), isNull);

    await expectLater(
      DocumentService.openRecent('bad-deck'),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      DocumentService.openRecent('missing'),
      completion(isNull),
    );
  });

  test('reader falls back to slide parts when presentation rels are absent',
      () async {
    final presentation = const Presentation(
      id: 'fallback',
      title: 'Fallback',
      slides: [
        Slide(
          id: 's1',
          index: 0,
          elements: [
            SlideElement(id: 't1', type: SlideElementType.text, text: 'One'),
          ],
        ),
        Slide(
          id: 's2',
          index: 1,
          elements: [
            SlideElement(id: 't2', type: SlideElementType.text, text: 'Two'),
          ],
        ),
      ],
    );
    final bytes = await writePptx(presentation);
    // Strip presentation.xml and its relationships while keeping slide parts.
    final archive = ZipDecoder().decodeBytes(bytes);
    final rebuilt = Archive();
    for (final file in archive) {
      if (!file.isFile) continue;
      final name = file.name.toLowerCase();
      if (name == 'ppt/presentation.xml' ||
          name == 'ppt/_rels/presentation.xml.rels') {
        continue;
      }
      rebuilt.addFile(file);
    }
    final broken = ZipEncoder().encode(rebuilt);

    final reopened = await PptxReader().readPptxBytes(broken, title: 'Fallback');
    expect(reopened.slides, hasLength(2));
    expect(reopened.slides[0].elements.single.text, 'One');
    expect(reopened.slides[1].elements.single.text, 'Two');
  });
}
