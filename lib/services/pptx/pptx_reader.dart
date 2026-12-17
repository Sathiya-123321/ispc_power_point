// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:xml/xml.dart' as xml;
import 'package:uuid/uuid.dart';

import '../../data/models/animation_effect.dart';
import '../../data/models/comment.dart';
import '../../data/models/ink_stroke.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';
import '../../data/models/slide_recording.dart';
import '../../data/models/transition_effect.dart';

/// Reads a .pptx (OOXML) file and converts it to our internal Presentation model.
class PptxReader {
  PptxReader({Directory? assetDirectory})
    : _assetDirectoryOverride = assetDirectory;

  static const _uuid = Uuid();

  static const int _slideWidthEmu = 9144000;
  static const int _slideHeightEmu = 6858000;

  // Convert EMU â†’ slide canvas units (800 Ã— 600)
  static double _fromEmuX(int emu) => emu / _slideWidthEmu * 800;
  static double _fromEmuY(int emu) => emu / _slideHeightEmu * 600;

  final Directory? _assetDirectoryOverride;
  Directory? _resolvedAssetDirectory;
  final Map<String, Uint8List> _mediaBytes = <String, Uint8List>{};
  final Map<String, Uint8List> _mediaBytesLower = <String, Uint8List>{};
  final Map<String, String> _restoredAssetPaths = <String, String>{};

  static String _normalizePartName(String name) {
    var normalized = name.replaceAll('\\', '/');
    while (normalized.startsWith('/')) {
      normalized = normalized.substring(1);
    }
    return normalized;
  }

  Future<Directory?> _prepareAssetDirectory() async {
    final candidates = <Directory>[];
    if (_assetDirectoryOverride != null) {
      candidates.add(_assetDirectoryOverride);
    }
    try {
      final temp = await getTemporaryDirectory();
      candidates.add(
        Directory('${temp.path}${Platform.pathSeparator}ispc_assets'),
      );
    } catch (_) {
      // Plugin not available (unit tests) or no temp directory; fall through.
    }
    try {
      candidates.add(
        Directory(
          '${Directory.systemTemp.path}${Platform.pathSeparator}ispc_assets',
        ),
      );
    } catch (_) {}

    for (final dir in candidates) {
      try {
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final probe = File(
          '${dir.path}${Platform.pathSeparator}'
          '.write_test_${DateTime.now().microsecondsSinceEpoch}',
        );
        await probe.writeAsBytes(const [0], flush: true);
        try {
          await probe.delete();
        } catch (_) {}
        return dir;
      } catch (_) {
        // Try the next candidate directory.
      }
    }
    return null;
  }

  String? _writeAssetFile(Uint8List bytes, String extension, String prefix) {
    final dir = _resolvedAssetDirectory;
    if (dir == null || bytes.isEmpty) return null;
    try {
      final file = File(
        '${dir.path}${Platform.pathSeparator}'
        '${prefix}_${_uuid.v4()}.$extension',
      );
      file.writeAsBytesSync(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Uint8List? _mediaBytesFor(String rawPath) {
    final path = _normalizePartName(rawPath);
    if (path.isEmpty) return null;
    final candidates = <String>[path];
    if (path.startsWith('ppt/')) {
      candidates.add(path.substring(4));
    } else {
      candidates.add('ppt/$path');
    }
    for (final candidate in candidates) {
      final bytes =
          _mediaBytes[candidate] ?? _mediaBytesLower[candidate.toLowerCase()];
      if (bytes != null && bytes.isNotEmpty) return bytes;
    }
    return null;
  }

  String? _findPartIgnoreCase(Map<String, String> parts, String path) {
    final wanted = path.toLowerCase();
    for (final key in parts.keys) {
      if (key.toLowerCase() == wanted) return key;
    }
    return null;
  }

  Future<Presentation> readPptxBytes(
    List<int> bytes, {
    String title = 'Imported',
  }) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException(
        'The file is not a valid PowerPoint presentation.',
      );
    }
    _mediaBytes.clear();
    _mediaBytesLower.clear();
    _restoredAssetPaths.clear();
    _resolvedAssetDirectory = await _prepareAssetDirectory();

    // Collect all XML parts by path and media bytes.
    final parts = <String, String>{};
    for (final file in archive) {
      if (!file.isFile) continue;
      final name = _normalizePartName(file.name);
      if (name.isEmpty) continue;
      final List<int> content = file.content;
      final lower = name.toLowerCase();
      if (lower.endsWith('.xml') || lower.endsWith('.rels')) {
        try {
          parts[name] = utf8.decode(content, allowMalformed: true);
        } catch (_) {}
      } else {
        final data = Uint8List.fromList(content);
        _mediaBytes[name] = data;
        _mediaBytesLower[lower] = data;
      }
    }

    // Parse presentation.xml to get slide order
    final presKey =
        parts.containsKey('ppt/presentation.xml')
        ? 'ppt/presentation.xml'
        : _findPartIgnoreCase(parts, 'ppt/presentation.xml');
    final presXml = presKey == null ? '' : (parts[presKey] ?? '');
    final slideIds = _parseSlideIds(presXml, parts);
    if (presKey == null && slideIds.isEmpty) {
      throw const FormatException(
        'The file is not a valid PowerPoint presentation.',
      );
    }
    if (slideIds.isEmpty) {
      throw const FormatException(
        'The presentation contains no readable slides.',
      );
    }

    final slides = <Slide>[];
    for (int i = 0; i < slideIds.length; i++) {
      final slidePath = slideIds[i];
      final slideXml = parts[slidePath];
      if (slideXml == null || slideXml.trim().isEmpty) {
        throw FormatException('Slide ${i + 1} could not be read.');
      }
      final slide = _parseSlide(slideXml, i, slidePath, parts);
      slides.add(slide);
    }

    final deck = _parseDeckMetadata(presXml);
    Color deckColor(Object? value, Color fallback) =>
        value is int ? Color(value) : fallback;

    return Presentation(
      id: _uuid.v4(),
      title: title,
      slides: slides,
      themeName: deck?['themeName']?.toString() ?? 'Office',
      themePrimary: deckColor(deck?['themePrimary'], const Color(0xFFD24726)),
      themeSecondary: deckColor(
        deck?['themeSecondary'],
        const Color(0xFF4472C4),
      ),
      themeFont: deck?['themeFont']?.toString() ?? 'Calibri',
      slideBackground: deckColor(deck?['slideBackground'], Colors.white),
      hideBackgroundGraphics: deck?['hideBackgroundGraphics'] == true,
      isMarkedFinal: deck?['isMarkedFinal'] == true,
    );
  }

  /// Reads the app-specific presentation-wide metadata (design theme) written
  /// by [PptxWriter]. Third-party files simply fall back to defaults.
  Map<String, Object?>? _parseDeckMetadata(String presXml) {
    if (presXml.isEmpty) return null;
    try {
      final doc = xml.XmlDocument.parse(presXml);
      final node = doc.descendants
          .whereType<xml.XmlElement>()
          .where(
            (element) =>
                element.name.local == 'deckData' &&
                element.name.namespaceUri == _ispcNs,
          )
          .firstOrNull;
      if (node == null || node.innerText.trim().isEmpty) return null;
      final decoded = utf8.decode(base64Decode(node.innerText.trim()));
      final data = jsonDecode(decoded);
      if (data is! Map) return null;
      return Map<String, Object?>.from(data);
    } catch (e) {
      print('PPTX Reader: error parsing deck data: $e');
      return null;
    }
  }

  List<String> _parseSlideIds(String presXml, Map<String, String> parts) {
    final slideIds = <String>[];
    if (presXml.isNotEmpty) {
      try {
        final doc = xml.XmlDocument.parse(presXml);
        final relsKey =
            parts.containsKey('ppt/_rels/presentation.xml.rels')
            ? 'ppt/_rels/presentation.xml.rels'
            : _findPartIgnoreCase(
                parts,
                'ppt/_rels/presentation.xml.rels',
              );
        final relsContent = relsKey == null ? '' : (parts[relsKey] ?? '');
        final relMap = <String, String>{};
        if (relsContent.isNotEmpty) {
          try {
            final relsDoc = xml.XmlDocument.parse(relsContent);
            for (final rel in relsDoc.findAllElements('Relationship')) {
              final id = rel.getAttribute('Id') ?? '';
              final target = rel.getAttribute('Target') ?? '';
              if (id.isEmpty || target.isEmpty) continue;
              var resolved = _resolveTarget('ppt/presentation.xml', target);
              if (!resolved.toLowerCase().contains('slides/slide')) {
                resolved = 'ppt/${_normalizePartName(target).replaceAll('../', '')}';
              }
              final lower = resolved.toLowerCase();
              if (!lower.contains('slides/slide') || !lower.endsWith('.xml')) {
                continue;
              }
              relMap[id] =
                  parts.containsKey(resolved)
                      ? resolved
                      : (_findPartIgnoreCase(parts, resolved) ?? resolved);
            }
          } catch (_) {
            // Fall through to slide file discovery below.
          }
        }

        for (final sldId in doc.findAllElements('p:sldId')) {
          final rId =
              sldId.getAttribute('r:id') ?? sldId.getAttribute('id') ?? '';
          final path = relMap[rId];
          if (path != null &&
              parts.containsKey(path) &&
              !slideIds.contains(path)) {
            slideIds.add(path);
          }
        }
      } catch (e) {
        print('PPTX Reader: error parsing presentation.xml: $e');
      }
    }
    if (slideIds.isEmpty) {
      // Legacy/partially malformed packages may be missing presentation
      // relationships. Recover the slide parts in natural numeric order.
      final slideParts = parts.keys.where((key) {
        final lower = key.toLowerCase();
        return RegExp(r'^ppt/slides/slide\d+\.xml$').hasMatch(lower);
      }).toList();
      int slideNumber(String path) {
        final match = RegExp(r'slide(\d+)\.xml$', caseSensitive: false)
            .firstMatch(path);
        return int.tryParse(match?.group(1) ?? '') ?? 0;
      }
      slideParts.sort((a, b) {
        final numCompare = slideNumber(a).compareTo(slideNumber(b));
        return numCompare != 0 ? numCompare : a.compareTo(b);
      });
      for (final path in slideParts) {
        if (!slideIds.contains(path)) slideIds.add(path);
      }
    }
    return slideIds;
  }

  Slide _parseSlide(
    String slideXml,
    int index,
    String slidePath,
    Map<String, String> parts,
  ) {
    try {
      final doc = xml.XmlDocument.parse(slideXml);
      final metadata = _parseSlideMetadata(doc);
      final elements = <SlideElement>[];
      final rels = _relsForPart(slidePath, parts);

      if (metadata != null && metadata.elements.isNotEmpty) {
        elements.addAll(metadata.elements);
      } else {
        for (final sp in doc.findAllElements('p:sp')) {
          final el = _parseShape(sp);
          if (el != null) elements.add(el);
        }
        for (final pic in doc.findAllElements('p:pic')) {
          final el = _parsePicture(pic, rels);
          if (el != null) elements.add(el);
        }
        if (elements.isEmpty && metadata != null) {
          elements.addAll(metadata.elements);
        }
      }
      final bg = metadata?.backgroundColor ?? _parseBackgroundColor(doc);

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

      final transition = _parseTransition(doc);

      return Slide(
        id: metadata?.slideId?.isNotEmpty == true
            ? metadata!.slideId!
            : _uuid.v4(),
        index: index,
        layout: metadata?.layout ?? SlideLayoutType.titleSlide,
        elements: elements,
        notes: notes,
        backgroundColor: bg,
        transition: transition,
        animations: metadata?.animations ?? const [],
        isHidden: metadata?.isHidden ?? false,
        rehearsedDurationMs: metadata?.rehearsedDurationMs,
        recording: metadata?.recording,
        comments: metadata?.comments ?? const [],
        inkStrokes: metadata?.inkStrokes ?? const [],
      );
    } catch (e) {
      print('PPTX Reader: error parsing slide $index: $e');
      throw FormatException('Slide ${index + 1} could not be read.');
    }
  }

  static const String _ispcNs = 'https://ispc.local/pptx';
  static const String _p14Ns =
      'http://schemas.microsoft.com/office/powerpoint/2010/main';

  /// Reads the app-specific full-fidelity payload written by [PptxWriter].
  /// Returns null for third-party files, which fall back to standard shape
  /// parsing.
  _SlideMetadata? _parseSlideMetadata(xml.XmlDocument doc) {
    final node = doc.descendants
        .whereType<xml.XmlElement>()
        .where((element) => element.name.local == 'slideData')
        .firstOrNull;
    if (node == null || node.innerText.trim().isEmpty) return null;

    try {
      final decoded = utf8.decode(base64Decode(node.innerText.trim()));
      final data = jsonDecode(decoded);
      if (data is! Map) return null;
      final map = Map<String, Object?>.from(data);

      final elements = <SlideElement>[];
      final rawElements = map['elements'];
      if (rawElements is List) {
        for (final entry in rawElements) {
          if (entry is! Map) continue;
          try {
            var element = SlideElement.fromJson(
              Map<String, Object?>.from(entry),
            );
            if (element.id.isEmpty) {
              element = element.copyWith(id: _uuid.v4());
            }
            final imagePath = _restoreAssetPath(
              entry['embeddedImagePath'],
              element.imagePath,
            );
            final mediaPath = _restoreAssetPath(
              entry['embeddedMediaPath'],
              element.mediaPath,
            );
            if (imagePath != element.imagePath ||
                mediaPath != element.mediaPath) {
              element = element.copyWith(
                imagePath: imagePath,
                mediaPath: mediaPath,
              );
            }
            elements.add(element);
          } catch (e) {
            print('PPTX Reader: skipping unreadable element: $e');
          }
        }
      }
      final elementIds = elements.map((element) => element.id).toSet();

      final animations = <AnimationEffect>[];
      final rawAnimations = map['animations'];
      if (rawAnimations is List) {
        for (final entry in rawAnimations) {
          if (entry is! Map) continue;
          try {
            final animation = Map<String, Object?>.from(entry);
            final elementId = animation['elementId']?.toString() ?? '';
            if (!elementIds.contains(elementId)) continue;

            final typeName = animation['type']?.toString() ?? '';
            final type = AnimationType.values.firstWhere(
              (value) => value.name == typeName,
              orElse: () => AnimationType.fade,
            );
            final startName = animation['start']?.toString() ?? '';
            final start = AnimationStart.values.firstWhere(
              (value) => value.name == startName,
              orElse: () => AnimationStart.onClick,
            );
            final id = animation['id']?.toString() ?? '';
            final trigger = animation['triggerElementId']?.toString() ?? '';
            final duration = animation['durationMs'];
            final delay = animation['delayMs'];

            animations.add(
              AnimationEffect(
                id: id.isEmpty ? _uuid.v4() : id,
                elementId: elementId,
                type: type,
                option: animation['option']?.toString() ?? '',
                start: start,
                durationMs: duration is num
                    ? duration.toInt().clamp(10, 60000)
                    : type.defaultDurationMs,
                delayMs: delay is num ? delay.toInt().clamp(0, 60000) : 0,
                triggerElementId: elementIds.contains(trigger) ? trigger : '',
              ),
            );
          } catch (_) {}
        }
      }

      final layoutName = map['layout']?.toString() ?? '';
      final layout = SlideLayoutType.values.firstWhere(
        (value) => value.name == layoutName,
        orElse: () => SlideLayoutType.titleSlide,
      );
      final backgroundValue = map['backgroundColor'];
      final background = backgroundValue is int ? Color(backgroundValue) : null;
      final rehearsedValue = map['rehearsedDurationMs'];
      SlideRecording? recording;
      try {
        recording = SlideRecording.fromJson(map['recording']);
      } catch (_) {
        recording = null;
      }

      final inkStrokes = <InkStroke>[];
      final rawInk = map['inkStrokes'];
      if (rawInk is List) {
        for (final entry in rawInk) {
          if (entry is! Map) continue;
          try {
            final stroke = InkStroke.fromJson(Map<String, Object?>.from(entry));
            if (stroke.points.length >= 2) inkStrokes.add(stroke);
          } catch (_) {}
        }
      }

      final comments = <Comment>[];
      final rawComments = map['comments'];
      if (rawComments is List) {
        for (final entry in rawComments) {
          if (entry is! Map) continue;
          try {
            final comment = Map<String, Object?>.from(entry);
            final id = comment['id']?.toString() ?? '';
            final message = comment['message']?.toString() ?? '';
            if (id.isEmpty && message.isEmpty) continue;
            comments.add(
              Comment(
                id: id.isEmpty ? _uuid.v4() : id,
                author: comment['author']?.toString() ?? '',
                message: message,
                createdAt:
                    DateTime.tryParse(
                      comment['createdAt']?.toString() ?? '',
                    ) ??
                    DateTime.now(),
              ),
            );
          } catch (_) {}
        }
      }

      return _SlideMetadata(
        slideId: map['slideId']?.toString(),
        layout: layout,
        backgroundColor: background,
        elements: elements,
        animations: animations,
        isHidden: map['isHidden'] == true,
        rehearsedDurationMs: rehearsedValue is num
            ? rehearsedValue.toInt().clamp(0, 3600000)
            : null,
        recording: recording,
        comments: comments,
        inkStrokes: inkStrokes,
      );
    } catch (e) {
      print('PPTX Reader: error parsing app slide data: $e');
      return null;
    }
  }

  /// Restores an asset that the writer embedded in the pptx package. Older
  /// files (and network URLs) keep their original path unchanged.
  String _restoreAssetPath(Object? embedded, Object? original) {
    final fallback = original?.toString() ?? '';
    final archivePath = _normalizePartName(embedded?.toString() ?? '');
    if (archivePath.isEmpty) return fallback;

    final cached = _restoredAssetPaths[archivePath];
    if (cached != null) return cached;

    final bytes = _mediaBytesFor(archivePath);
    if (bytes == null || bytes.isEmpty) return fallback;

    final extension = _assetExtension(archivePath);
    final path = _writeAssetFile(bytes, extension, 'ispc_asset');
    if (path == null) return fallback;
    _restoredAssetPaths[archivePath] = path;
    return path;
  }

  static String _assetExtension(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'bin';
    final extension = name.substring(dot + 1).toLowerCase();
    final cleaned = extension.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return cleaned.isEmpty ? 'bin' : cleaned;
  }

  /// Reads the slide transition. Standard OOXML effects are recognized, and
  /// the `ispc:*` attributes written by this application take precedence so
  /// Morph/Shape and exact timings survive a save/reopen round-trip.
  TransitionEffect _parseTransition(xml.XmlDocument doc) {
    final transition = doc.findAllElements('p:transition').firstOrNull;
    if (transition == null) return const TransitionEffect();

    String? attrNs(xml.XmlElement element, String local, String ns) =>
        element.getAttribute(local, namespaceUri: ns);

    final customType = attrNs(transition, 'type', _ispcNs);
    final customOption = attrNs(transition, 'option', _ispcNs);
    final customSound = attrNs(transition, 'sound', _ispcNs);

    SlideTransitionType type = SlideTransitionType.none;
    String option = customOption ?? '';

    if (customType != null) {
      type = SlideTransitionType.values.firstWhere(
        (value) => value.name == customType,
        orElse: () => SlideTransitionType.none,
      );
    } else {
      final effect = transition.childElements
          .where((el) => _transitionEffectNames.contains(el.name.local))
          .firstOrNull;
      if (effect != null) {
        final parsed = _parseEffectElement(effect);
        type = parsed.$1;
        if (option.isEmpty) option = parsed.$2;
      }
    }

    var durationMs = 700;
    final exactDuration =
        int.tryParse(attrNs(transition, 'dur', _p14Ns) ?? '') ??
        int.tryParse(attrNs(transition, 'duration', _ispcNs) ?? '');
    if (exactDuration != null) {
      durationMs = exactDuration;
    } else {
      durationMs = switch (transition.getAttribute('spd')) {
        'fast' => 500,
        'slow' => 1500,
        _ => 700,
      };
    }

    final advClick = transition.getAttribute('advClick');
    final advanceOnClick = advClick != '0' && advClick != 'false';

    final advTm = int.tryParse(transition.getAttribute('advTm') ?? '');
    final advanceAfter = advTm != null && advTm > 0;
    final customAfterMs = int.tryParse(
      attrNs(transition, 'afterMs', _ispcNs) ?? '',
    );

    var sound = customSound ?? '';
    if (sound.isEmpty) {
      final snd = transition
          .findAllElements('p:sndAc')
          .firstOrNull
          ?.findAllElements('p:snd')
          .firstOrNull;
      final name = (snd?.getAttribute('name') ?? '').toLowerCase();
      if (name.contains('click')) {
        sound = 'Click';
      } else if (name.contains('alert')) {
        sound = 'Alert';
      }
    }

    return TransitionEffect(
      type: type,
      option: option,
      durationMs: durationMs.clamp(100, 10000),
      advanceOnClick: advanceOnClick,
      advanceAfter: advanceAfter,
      advanceAfterMs: (customAfterMs ?? advTm ?? 5000).clamp(500, 600000),
      sound: sound,
    );
  }

  static const Set<String> _transitionEffectNames = {
    'fade',
    'push',
    'wipe',
    'split',
    'reveal',
    'randomBar',
    'circle',
    'uncover',
    'cover',
    'cut',
    'dissolve',
    'morph',
  };

  (SlideTransitionType, String) _parseEffectElement(xml.XmlElement effect) {
    String dir() => switch (effect.getAttribute('dir')) {
      'l' => 'l',
      'r' => 'r',
      'u' => 't',
      'd' => 'b',
      _ => 'r',
    };

    switch (effect.name.local) {
      case 'fade':
        return (SlideTransitionType.fade, '');
      case 'push':
        return (SlideTransitionType.push, dir());
      case 'wipe':
        return (SlideTransitionType.wipe, dir());
      case 'split':
        final orient = effect.getAttribute('orient') == 'vert'
            ? 'vert'
            : 'horz';
        final direction = effect.getAttribute('dir') == 'in' ? 'In' : 'Out';
        return (SlideTransitionType.split, '$orient$direction');
      case 'reveal':
        final direction = effect.getAttribute('dir') == 'l' ? 'l' : 'r';
        final thruBlk = effect.getAttribute('thruBlk');
        final black = thruBlk == '1' || thruBlk == 'true';
        return (
          SlideTransitionType.reveal,
          black ? '${direction}Black' : direction,
        );
      case 'randomBar':
        return (
          SlideTransitionType.randomBars,
          effect.getAttribute('dir') == 'vert' ? 'vert' : 'horz',
        );
      case 'circle':
        return (SlideTransitionType.shape, 'in');
      case 'uncover':
        return (SlideTransitionType.uncover, dir());
      case 'cover':
        return (SlideTransitionType.cover, dir());
      case 'cut':
        return (SlideTransitionType.cut, '');
      case 'dissolve':
        return (SlideTransitionType.dissolve, '');
      case 'morph':
        return (
          SlideTransitionType.morph,
          effect.getAttribute('option') ?? 'byObject',
        );
      default:
        return (SlideTransitionType.none, '');
    }
  }

  Map<String, String> _relsForPart(String partPath, Map<String, String> parts) {
    final normalized = partPath.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    final dir = idx >= 0 ? normalized.substring(0, idx) : '';
    final name = idx >= 0 ? normalized.substring(idx + 1) : normalized;
    final relPath = '$dir/_rels/$name.rels';
    final relXml = parts[relPath] ?? '';
    final map = <String, String>{};
    if (relXml.isEmpty) return map;
    try {
      final doc = xml.XmlDocument.parse(relXml);
      for (final rel in doc.findAllElements('Relationship')) {
        final id = rel.getAttribute('Id') ?? '';
        final target = rel.getAttribute('Target') ?? '';
        if (id.isEmpty || target.isEmpty) continue;
        map[id] = _resolveTarget(normalized, target);
      }
    } catch (_) {}
    return map;
  }

  String _resolveTarget(String partPath, String target) {
    if (target.startsWith('/')) return target.substring(1);
    final normalized = partPath.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    final dir = idx >= 0 ? normalized.substring(0, idx) : '';
    final stack = <String>[];
    for (final seg in ('$dir/$target').split('/')) {
      if (seg.isEmpty || seg == '.') continue;
      if (seg == '..') {
        if (stack.isNotEmpty) stack.removeLast();
        continue;
      }
      stack.add(seg);
    }
    return stack.join('/');
  }

  Color? _parseBackgroundColor(xml.XmlDocument doc) {
    try {
      final bg = doc.findAllElements('p:bg').firstOrNull;
      if (bg == null) return null;
      // solidFill can be direct or inside bgPr
      final srgb = bg.findAllElements('a:srgbClr').firstOrNull;
      if (srgb != null) {
        final val = srgb.getAttribute('val');
        if (val != null && val.length == 6) {
          return Color(int.parse('FF$val', radix: 16));
        }
      }
      final scheme = bg.findAllElements('a:schemeClr').firstOrNull;
      if (scheme != null) {
        final lumMod = scheme.findAllElements('a:lumMod').firstOrNull?.getAttribute('val');
        final lumOff = scheme.findAllElements('a:lumOff').firstOrNull?.getAttribute('val');
        // Best-effort: treat scheme bg1/bg2 with luminance as white/near-white.
        final val = scheme.getAttribute('val') ?? '';
        if (val == 'bg1' || val == 'lt1') return Colors.white;
        if (val == 'bg2' || val == 'lt2') return const Color(0xFFF2F2F2);
        if (val == 'dk1' || val == 'tx1') return const Color(0xFF111111);
        if (lumOff != null) {
          final off = (int.tryParse(lumOff) ?? 0) / 100000.0;
          final v = (off * 255).clamp(0, 255).round();
          return Color.fromARGB(255, v, v, v);
        }
        if (lumMod != null) {
          final mod = (int.tryParse(lumMod) ?? 100000) / 100000.0;
          final v = (mod * 255).clamp(0, 255).round();
          return Color.fromARGB(255, v, v, v);
        }
      }
    } catch (_) {}
    return null;
  }

  SlideElement? _parsePicture(xml.XmlElement pic, Map<String, String> rels) {
    try {
      final xfrm = pic.findAllElements('a:xfrm').firstOrNull;
      final off = xfrm?.findAllElements('a:off').firstOrNull;
      final ext = xfrm?.findAllElements('a:ext').firstOrNull;
      final x = _fromEmuX(int.tryParse(off?.getAttribute('x') ?? '0') ?? 0);
      final y = _fromEmuY(int.tryParse(off?.getAttribute('y') ?? '0') ?? 0);
      final w = _fromEmuX(int.tryParse(ext?.getAttribute('cx') ?? '2000000') ?? 2000000);
      final h = _fromEmuY(int.tryParse(ext?.getAttribute('cy') ?? '1500000') ?? 1500000);

      final blip = pic.findAllElements('a:blip').firstOrNull;
      final embed = blip?.getAttribute('r:embed') ?? blip?.getAttribute('embed');
      if (embed == null || embed.isEmpty) return null;
      final target = rels[embed];
      if (target == null) return null;
      final bytes = _mediaBytesFor(target);
      if (bytes == null || bytes.isEmpty) return null;

      final extName = _assetExtension(target);
      final restoredPath = _writeAssetFile(bytes, extName, 'ispc_open');
      if (restoredPath == null) return null;

      return SlideElement(
        id: _uuid.v4(),
        type: SlideElementType.image,
        x: x.clamp(0, 760),
        y: y.clamp(0, 560),
        width: w.clamp(20, 800),
        height: h.clamp(20, 600),
        imagePath: restoredPath,
      );
    } catch (_) {
      return null;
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
      final w = _fromEmuX(
        int.tryParse(ext?.getAttribute('cx') ?? '400000') ?? 400000,
      );
      final h = _fromEmuY(
        int.tryParse(ext?.getAttribute('cy') ?? '200000') ?? 200000,
      );
      final rotRaw = int.tryParse(xfrm.getAttribute('rot') ?? '0') ?? 0;
      final rot = rotRaw / 60000.0;

      // Collect all text
      final paragraphs = sp.findAllElements('a:p');
      final textParts = <String>[];
      for (final para in paragraphs) {
        final runs = para
            .findAllElements('a:t')
            .map((e) => e.innerText)
            .join('');
        if (runs.isNotEmpty) textParts.add(runs);
      }
      final text = textParts.join('\n');

      // Text formatting from first run
      final firstRpr = sp.findAllElements('a:rPr').firstOrNull;
      final sz =
          double.tryParse(firstRpr?.getAttribute('sz') ?? '2400') ?? 2400;
      final fontSize = sz / 100;
      final isBold = firstRpr?.getAttribute('b') == '1';
      final isItalic = firstRpr?.getAttribute('i') == '1';
      final isUnderline = firstRpr?.getAttribute('u') == 'sng';
      final isStrikethrough =
          (firstRpr?.getAttribute('strike') ?? '').isNotEmpty;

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

class _SlideMetadata {
  final String? slideId;
  final SlideLayoutType layout;
  final Color? backgroundColor;
  final List<SlideElement> elements;
  final List<AnimationEffect> animations;
  final bool isHidden;
  final int? rehearsedDurationMs;
  final SlideRecording? recording;
  final List<Comment> comments;
  final List<InkStroke> inkStrokes;

  const _SlideMetadata({
    required this.slideId,
    required this.layout,
    required this.backgroundColor,
    required this.elements,
    required this.animations,
    required this.isHidden,
    this.rehearsedDurationMs,
    this.recording,
    this.comments = const [],
    this.inkStrokes = const [],
  });
}
