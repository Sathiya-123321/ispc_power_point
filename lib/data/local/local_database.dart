import 'dart:convert';
import 'dart:typed_data';

import 'package:hive_flutter/hive_flutter.dart';

const _idKeys = ['id', 'deckId', 'deck_id', 'documentId', 'document_id'];
const _nameKeys = ['name', 'title', 'fileName', 'file_name'];
const _modifiedKeys = [
  'modified',
  'modifiedAt',
  'modified_at',
  'updatedAt',
  'updated_at',
  'lastModified',
  'last_modified',
  'date',
];
const _slideCountKeys = [
  'slideCount',
  'slide_count',
  'slidesCount',
  'slides_count',
  'slides',
];
const _byteSizeKeys = ['byteSize', 'byte_size', 'size', 'length'];
const _filePathKeys = [
  'filePath',
  'file_path',
  'path',
  'localPath',
  'local_path',
  'pptxPath',
  'pptx_path',
  'fileUri',
  'file_uri',
  'uri',
];
const _contentKeys = [
  'contentBase64',
  'content_base64',
  'pptxBase64',
  'pptx_base64',
  'bytesBase64',
  'bytes_base64',
  'fileBase64',
  'file_base64',
  'base64',
  'content',
  'data',
  'bytes',
  'pptxBytes',
  'pptx_bytes',
  'fileBytes',
  'file_bytes',
];

Object? _firstValue(Map<dynamic, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value != null) return value;
  }
  return null;
}

String _asString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  return fallback;
}

String _firstString(
  Map<dynamic, dynamic> map,
  List<String> keys, {
  String fallback = '',
}) {
  for (final key in keys) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value;
  }
  return fallback;
}

int _asInt(Object? value, int fallback) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    return int.tryParse(trimmed) ??
        double.tryParse(trimmed)?.toInt() ??
        fallback;
  }
  return fallback;
}

DateTime? _asDateTime(Object? value) {
  if (value is DateTime) return value;
  if (value is int) {
    final millis = value.abs() < 100000000000 ? value * 1000 : value;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
  if (value is num) {
    final raw = value.toInt();
    final millis = raw.abs() < 100000000000 ? raw * 1000 : raw;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) return parsed;
    final numeric = int.tryParse(trimmed);
    if (numeric != null) {
      final millis = numeric.abs() < 100000000000 ? numeric * 1000 : numeric;
      return DateTime.fromMillisecondsSinceEpoch(millis);
    }
  }
  return null;
}

String _normalizeBase64String(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return '';
  if (value.startsWith('data:')) {
    final comma = value.indexOf(',');
    if (comma > 0) value = value.substring(comma + 1).trim();
  }
  if (value.contains('\n') ||
      value.contains('\r') ||
      value.contains(' ') ||
      value.contains('\t')) {
    value = value.replaceAll(RegExp(r'\s+'), '');
  }
  if (value.contains('-') || value.contains('_')) {
    value = value.replaceAll('-', '+').replaceAll('_', '/');
  }
  if (value.isEmpty) return '';
  final remainder = value.length % 4;
  if (remainder == 1) return '';
  if (remainder == 2) {
    value = '$value==';
  } else if (remainder == 3) {
    value = '$value=';
  }
  return value;
}

Uint8List? _decodeBytesValue(Object? value) {
  if (value is String) {
    final normalized = _normalizeBase64String(value);
    if (normalized.isEmpty) return null;
    try {
      final bytes = base64Decode(normalized);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }
  if (value is List) {
    final bytes = <int>[];
    for (final item in value) {
      if (item is int && item >= 0 && item <= 255) {
        bytes.add(item);
      } else {
        return null;
      }
    }
    return bytes.isEmpty ? null : Uint8List.fromList(bytes);
  }
  return null;
}

bool _looksLikePptxBytes(List<int> bytes) =>
    bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B;

List<int>? _decodeBytesFromMap(Map<dynamic, dynamic> map) {
  List<int>? firstDecoded;
  for (final key in _contentKeys) {
    final bytes = _decodeBytesValue(map[key]);
    if (bytes == null || bytes.isEmpty) continue;
    if (_looksLikePptxBytes(bytes)) return bytes;
    firstDecoded ??= bytes;
  }
  for (final value in map.values) {
    final bytes = _decodeBytesValue(value);
    if (bytes != null && _looksLikePptxBytes(bytes)) return bytes;
  }
  return firstDecoded;
}

String _readContentString(Map<dynamic, dynamic> map) {
  for (final key in _contentKeys) {
    final value = map[key];
    if (value is String) {
      final normalized = _normalizeBase64String(value);
      if (normalized.isNotEmpty) return normalized;
    } else if (value is List) {
      final bytes = _decodeBytesValue(value);
      if (bytes != null && bytes.isNotEmpty) {
        return base64Encode(bytes);
      }
    }
  }
  for (final value in map.values) {
    final bytes = _decodeBytesValue(value);
    if (bytes != null && _looksLikePptxBytes(bytes)) {
      return base64Encode(bytes);
    }
  }
  return '';
}

int _estimateBase64Size(String encoded) {
  if (encoded.isEmpty) return 0;
  var padding = 0;
  if (encoded.endsWith('==')) {
    padding = 2;
  } else if (encoded.endsWith('=')) {
    padding = 1;
  }
  return ((encoded.length * 3) ~/ 4 - padding).clamp(0, 1 << 62);
}

List<String> _filePathsFromMap(Map<dynamic, dynamic> map) {
  final paths = <String>[];
  for (final key in _filePathKeys) {
    final value = map[key];
    if (value is! String) continue;
    final trimmed = value.trim();
    if (trimmed.isEmpty || paths.contains(trimmed)) continue;
    paths.add(trimmed);
  }
  return paths;
}

class SavedDeckInfo {
  final String id;
  final String name;
  final DateTime modified;
  final int slideCount;
  final int byteSize;
  final String status;
  final String filePath;
  final String contentBase64;

  SavedDeckInfo({
    required this.id,
    required this.name,
    required this.modified,
    required this.slideCount,
    required this.byteSize,
    required this.status,
    this.filePath = '',
    this.contentBase64 = '',
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'modified': modified.toIso8601String(),
    'slideCount': slideCount,
    'byteSize': byteSize,
    'status': status,
    'filePath': filePath,
    'contentBase64': contentBase64,
  };

  factory SavedDeckInfo.fromMap(
    Map<dynamic, dynamic> map, {
    String fallbackId = '',
  }) {
    final id = _firstString(map, _idKeys, fallback: fallbackId);
    final name = _firstString(map, _nameKeys, fallback: 'Untitled');
    final modified = _asDateTime(_firstValue(map, _modifiedKeys));
    final contentBase64 = _readContentString(map);
    final rawSize = _asInt(_firstValue(map, _byteSizeKeys), -1);
    final byteSize = rawSize >= 0
        ? rawSize
        : _estimateBase64Size(contentBase64);
    final slideCount = _asInt(_firstValue(map, _slideCountKeys), 1);
    final status = _firstString(map, const ['status'], fallback: 'Saved locally');
    final filePath = _firstString(map, _filePathKeys);

    return SavedDeckInfo(
      id: id,
      name: name,
      modified: modified ?? DateTime.now(),
      slideCount: slideCount <= 0 ? 1 : slideCount,
      byteSize: byteSize,
      status: status,
      filePath: filePath,
      contentBase64: contentBase64,
    );
  }

  String get modifiedFormatted {
    final diff = DateTime.now().difference(modified);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${modified.year}-${modified.month.toString().padLeft(2, '0')}-${modified.day.toString().padLeft(2, '0')}';
  }

  String get sizeFormatted {
    if (byteSize < 1024) return '$byteSize B';
    if (byteSize < 1024 * 1024) {
      return '${(byteSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(byteSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _DeckRecord {
  final dynamic key;
  final Map<dynamic, dynamic> map;

  const _DeckRecord(this.key, this.map);

  String get keyString => key.toString();
}

class LocalDeckStorage {
  static const String boxName = 'saved_presentations_box';

  static Box get _box => Hive.box(boxName);

  static Future<void> init() async {
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox(boxName);
    }
  }

  static _DeckRecord? _findRecord(String id) {
    if (!Hive.isBoxOpen(boxName)) return null;
    final trimmed = id.trim();
    if (trimmed.isEmpty) return null;
    final box = _box;
    final direct = box.get(trimmed);
    if (direct is Map) return _DeckRecord(trimmed, direct);
    for (final key in box.keys) {
      if (key.toString() == trimmed) {
        final value = box.get(key);
        if (value is Map) return _DeckRecord(key, value);
      }
    }
    for (final key in box.keys) {
      final value = box.get(key);
      if (value is! Map) continue;
      final recordId = _firstString(value, _idKeys);
      if (recordId.trim() == trimmed) return _DeckRecord(key, value);
      // Some legacy records may have a non-string id value.
      final rawId = _firstValue(value, _idKeys);
      if (rawId != null && rawId.toString().trim() == trimmed) {
        return _DeckRecord(key, value);
      }
    }
    return null;
  }

  static List<SavedDeckInfo> getSavedDecks() {
    if (!Hive.isBoxOpen(boxName)) return [];
    final box = _box;
    final List<SavedDeckInfo> list = [];
    for (final key in box.keys) {
      final value = box.get(key);
      if (value is! Map) continue;
      try {
        list.add(SavedDeckInfo.fromMap(value, fallbackId: key.toString()));
      } catch (_) {
        // Ignore a corrupt record so one bad entry cannot hide the rest of
        // the user's presentations from Recent.
      }
    }
    list.sort((a, b) => b.modified.compareTo(a.modified));
    return list;
  }

  /// Look up a single saved deck. Matches both the Hive box key and the id
  /// stored inside legacy records whose key and payload id diverged.
  static SavedDeckInfo? getSavedDeck(String id) {
    final record = _findRecord(id);
    if (record == null) return null;
    try {
      return SavedDeckInfo.fromMap(record.map, fallbackId: record.keyString);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveDeck(SavedDeckInfo deck) async {
    if (!Hive.isBoxOpen(boxName)) await init();
    final existing = _findRecord(deck.id);
    final targetKey = existing?.key ?? deck.id;
    final map = deck.toMap();
    if (existing != null) {
      // A metadata-only update must never discard the persisted presentation
      // bytes (or the last known file location) of an existing Recent record.
      if (deck.contentBase64.trim().isEmpty) {
        final existingContent = _readContentString(existing.map);
        if (existingContent.isNotEmpty) {
          map['contentBase64'] = existingContent;
          final existingSize = _asInt(
            _firstValue(existing.map, _byteSizeKeys),
            -1,
          );
          if (existingSize > 0) map['byteSize'] = existingSize;
        }
      }
      if (deck.filePath.trim().isEmpty) {
        final existingPaths = _filePathsFromMap(existing.map);
        if (existingPaths.isNotEmpty) map['filePath'] = existingPaths.first;
      }
    }
    await _box.put(targetKey, map);
    // Flush immediately so a save survives the app being stopped or killed
    // right after the user returns to the home screen.
    await _box.flush();
  }

  /// Persist the actual .pptx bytes with the recent-deck metadata so a Recent
  /// entry can be reopened as the real presentation instead of a placeholder.
  static Future<void> saveDeckBytes(SavedDeckInfo deck, List<int> bytes) async {
    final withBytes = SavedDeckInfo(
      id: deck.id,
      name: deck.name,
      modified: deck.modified,
      slideCount: deck.slideCount,
      byteSize: bytes.length,
      status: deck.status,
      filePath: deck.filePath,
      contentBase64: base64Encode(bytes),
    );
    await saveDeck(withBytes);
  }

  /// Add recovered bytes to a legacy record without touching any original
  /// file on disk. Existing metadata (name, status, file path, extra legacy
  /// fields) is preserved under the same Hive key.
  static Future<void> cacheDeckBytes(String id, List<int> bytes) async {
    if (!Hive.isBoxOpen(boxName)) await init();
    final record = _findRecord(id);
    if (record == null || bytes.isEmpty) return;
    final updated = <String, dynamic>{};
    for (final entry in record.map.entries) {
      updated[entry.key.toString()] = entry.value;
    }
    updated['contentBase64'] = base64Encode(bytes);
    updated['byteSize'] = bytes.length;
    final existingId = _asString(updated['id']).trim();
    if (existingId.isEmpty) updated['id'] = record.keyString;
    await _box.put(record.key, updated);
    await _box.flush();
  }

  static List<int>? getDeckBytes(String id) {
    final record = _findRecord(id);
    if (record == null) return null;
    return _decodeBytesFromMap(record.map);
  }

  /// All persisted location aliases for a deck, in priority order.
  static List<String> getDeckFilePaths(String id) {
    final record = _findRecord(id);
    if (record == null) return const [];
    return _filePathsFromMap(record.map);
  }

  static String? getDeckFilePath(String id) {
    final paths = getDeckFilePaths(id);
    return paths.isEmpty ? null : paths.first;
  }

  static bool hasCanonicalContent(String id) {
    final record = _findRecord(id);
    if (record == null) return false;
    final raw = record.map['contentBase64'];
    return raw is String && raw.trim().isNotEmpty;
  }

  static Future<void> deleteDeck(String id) async {
    if (!Hive.isBoxOpen(boxName)) await init();
    final record = _findRecord(id);
    if (record != null) {
      await _box.delete(record.key);
      await _box.flush();
    }
  }

  static Future<void> clearAllDecks() async {
    if (!Hive.isBoxOpen(boxName)) await init();
    await _box.clear();
    await _box.flush();
  }
}
