import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../core/responsive/app_layout.dart';
import '../data/local/local_database.dart';
import '../data/models/presentation.dart';
import 'export/pdf_exporter.dart';
import 'pptx/pptx_reader.dart';
import 'pptx/pptx_writer.dart';

/// Real file-backed operations used by the File/Backstage screen and TitleBar.
class DocumentService {
  static String _displayName(Presentation p) =>
      p.title.replaceAll(' - ISPC POWER POINT', '');

  static String _sanitizeDeckBaseName(String raw) {
    var cleaned = raw
        .replaceAll(' - ISPC POWER POINT', '')
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
        .trim();
    cleaned = cleaned.replaceAll(RegExp(r'\.pptx$', caseSensitive: false), '');
    return cleaned.trim();
  }

  static String _safeName(Presentation p) {
    final cleaned = _sanitizeDeckBaseName(_displayName(p));
    return cleaned.isEmpty ? 'Presentation' : cleaned;
  }

  /// A private copy inside the app sandbox. Used on Android where a picked
  /// `content://` URI cannot be turned into a [File] path.
  static Future<String> _internalDeckPath(Presentation presentation) async {
    final dir = await getApplicationDocumentsDirectory();
    final decks = Directory('${dir.path}${Platform.pathSeparator}decks');
    if (!await decks.exists()) {
      await decks.create(recursive: true);
    }
    return '${decks.path}${Platform.pathSeparator}${_safeName(presentation)}.pptx';
  }

  /// Save to the current path, or ask for one when [saveAs] / no path.
  /// Returns the updated presentation only after the bytes are on disk.
  ///
  /// On Android the returned location from the system picker is a
  /// `content://` URI. It is not a filesystem path, so the app keeps a private
  /// working copy and writes the user-facing copy through the picker bytes.
  static Future<Presentation?> save(
    Presentation presentation, {
    bool saveAs = false,
  }) async {
    final generated = await PptxWriter().generatePptxBytes(presentation);
    final bytes = Uint8List.fromList(generated);

    String path = presentation.filePath;

    if (!isMobilePlatform) {
      if (saveAs || path.isEmpty) {
        final result = await FilePicker.saveFile(
          fileName: '${_safeName(presentation)}.pptx',
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.presentationml.presentation',
          allowedExtensions: ['pptx'],
          dialogTitle: saveAs ? 'Save As' : 'Save presentation',
        );
        if (result == null) return null;
        path = result.toFilePath();
      }
      if (!path.toLowerCase().endsWith('.pptx')) {
        path = '$path.pptx';
      }
      await File(path).writeAsBytes(bytes, flush: true);
    } else {
      // Always maintain a real private copy that Recent can reopen.
      path = await _internalDeckPath(presentation);
      await File(path).writeAsBytes(bytes, flush: true);
    }

    final savedAt = DateTime.now();
    final saved = presentation.copyWith(
      filePath: path,
      lastSavedAt: savedAt,
    );

    // Persist the actual bytes first so the saved presentation can always be
    // reopened from Recent, even if the optional system export dialog fails
    // or is cancelled.
    await LocalDeckStorage.saveDeckBytes(
      SavedDeckInfo(
        id: presentation.id,
        name: _displayName(presentation),
        modified: savedAt,
        slideCount: presentation.slides.length,
        byteSize: bytes.length,
        status: 'Saved locally',
        filePath: path,
      ),
      bytes,
    );

    if (isMobilePlatform &&
        (saveAs || presentation.filePath.isEmpty)) {
      // When the user explicitly saves/saves as, also write a user-visible
      // copy through SAF. The picker itself writes [bytes] on mobile.
      try {
        await FilePicker.saveFile(
          fileName: '${_safeName(presentation)}.pptx',
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.presentationml.presentation',
          allowedExtensions: ['pptx'],
          dialogTitle: saveAs ? 'Save a copy' : 'Save presentation',
        );
      } catch (_) {
        // Cancelling or failing the export copy must not discard the private
        // save that was already written and indexed for Recent.
      }
    }

    return saved;
  }

  static Future<Uint8List?> _readPickedBytes(PlatformFile picked) async {
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.isNotEmpty) return bytes;
    } catch (_) {
      // Fall back to the local path or XFile below.
    }

    final path = picked.path;
    if (path != null && path.isNotEmpty) {
      try {
        final uri = Uri.tryParse(path);
        final filePath =
            uri != null && uri.scheme == 'file' ? uri.toFilePath() : path;
        final file = File(filePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          if (bytes.isNotEmpty) return bytes;
        }
      } catch (_) {
        // Try the platform file abstraction last.
      }
    }

    try {
      final bytes = await picked.xFile.readAsBytes();
      if (bytes.isNotEmpty) return bytes;
    } catch (_) {
      // Reported as an unreadable selection below.
    }
    return null;
  }

  /// Pick and parse a real .pptx file into the editor model.
  ///
  /// The picked file's bytes are read directly. On desktop, the real path is
  /// used as a fallback when byte access fails.
  static Future<Presentation?> open() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pptx', 'ppt'],
    );
    if (result.isEmpty) return null;

    final picked = result.first;
    final bytes = await _readPickedBytes(picked);
    if (bytes == null) {
      throw StateError('The selected file could not be read.');
    }

    final title = picked.name.replaceAll(
      RegExp(r'\.pptx?$', caseSensitive: false),
      '',
    );
    final Presentation parsed;
    try {
      parsed = await PptxReader().readPptxBytes(bytes, title: title);
    } catch (e) {
      throw FormatException(
        'Could not parse "${picked.name}". The file may be corrupted or in an unsupported format.',
      );
    }

    // Keep the exact location when it is a real path. Android content URIs
    // are intentionally not persisted as file paths.
    final storedPath = isMobilePlatform ? '' : (picked.path ?? '');
    final presentation = parsed.copyWith(
      filePath: storedPath,
      lastSavedAt: DateTime.now(),
    );

    // Opening a deck should add it to Recent just like creating or saving one.
    // The bytes are kept because a mobile content URI cannot be reopened later.
    await LocalDeckStorage.saveDeckBytes(
      SavedDeckInfo(
        id: presentation.id,
        name: title,
        modified: DateTime.now(),
        slideCount: presentation.slides.length,
        byteSize: bytes.length,
        status: 'Opened',
        filePath: storedPath,
      ),
      bytes,
    );
    return presentation;
  }

  static bool _isAbsolutePath(String path) =>
      path.startsWith('/') ||
      path.startsWith(r'\\') ||
      RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);

  /// File locations that may hold the real presentation for a legacy Recent
  /// entry that has no embedded bytes in Hive.
  static Future<List<String>> _recoveryFilePaths(
    SavedDeckInfo info,
    String id,
  ) async {
    final paths = <String>[];

    void add(String raw) {
      var value = raw.trim();
      if (value.isEmpty) return;
      if (value.startsWith('file://')) {
        try {
          value = Uri.parse(value).toFilePath();
        } catch (_) {
          return;
        }
      } else if (value.startsWith('content://')) {
        // A transient SAF URI cannot be read with dart:io later.
        return;
      }
      if (value.isEmpty || paths.contains(value)) return;
      paths.add(value);
    }

    for (final path in LocalDeckStorage.getDeckFilePaths(id)) {
      add(path);
    }

    try {
      final documents = await getApplicationDocumentsDirectory();
      final separator = Platform.pathSeparator;

      // Relative legacy paths are stored relative to app documents.
      for (final path in paths.toList()) {
        if (!_isAbsolutePath(path)) {
          add('${documents.path}$separator$path');
        }
      }

      final baseName = _sanitizeDeckBaseName(info.name);
      if (baseName.isNotEmpty) {
        add('${documents.path}${separator}decks$separator$baseName.pptx');
        add('${documents.path}$separator$baseName.pptx');
      }

      final safeId = _sanitizeDeckBaseName(id);
      if (safeId.isNotEmpty && !id.startsWith('autosave_')) {
        add('${documents.path}${separator}decks$separator$safeId.pptx');
      }

      final decksDirectory = Directory('${documents.path}${separator}decks');
      final wanted = baseName.toLowerCase();
      if (wanted.isNotEmpty && await decksDirectory.exists()) {
        await for (final entity in decksDirectory.list(followLinks: false)) {
          if (entity is! File) continue;
          final fileName = entity.path.split(RegExp(r'[\\/]')).last;
          if (!fileName.toLowerCase().endsWith('.pptx')) continue;
          final stem = fileName
              .substring(0, fileName.length - '.pptx'.length)
              .toLowerCase();
          if (stem == wanted) add(entity.path);
        }
      }
    } catch (_) {
      // The stored paths are still tried above.
    }

    return paths;
  }

  /// Open a presentation previously stored in the Recent list.
  ///
  /// New records carry the real .pptx bytes in Hive. Legacy records without
  /// bytes, or with a mismatched id, are recovered from their stored local
  /// path or the app's private decks copy. Recovered bytes are cached back into
  /// Hive without modifying the original saved file or its contents.
  static Future<Presentation?> openRecent(String id) async {
    final info = LocalDeckStorage.getSavedDeck(id);
    if (info == null) return null;

    final name = info.name.trim().isEmpty ? 'Presentation' : info.name.trim();
    final failures = <Object>[];

    Future<Presentation?> tryParse(List<int> bytes) async {
      if (bytes.isEmpty) return null;
      try {
        return await PptxReader().readPptxBytes(bytes, title: name);
      } catch (error) {
        failures.add(error);
        return null;
      }
    }

    Presentation? parsed;
    List<int>? recoveredBytes;
    var usedFileFallback = false;
    String? usedFilePath;

    final embeddedBytes = LocalDeckStorage.getDeckBytes(id);
    if (embeddedBytes != null && embeddedBytes.isNotEmpty) {
      parsed = await tryParse(embeddedBytes);
      if (parsed != null) recoveredBytes = embeddedBytes;
    }

    if (parsed == null) {
      final candidatePaths = await _recoveryFilePaths(info, id);
      for (final path in candidatePaths) {
        try {
          final file = File(path);
          if (!await file.exists()) continue;
          final bytes = await file.readAsBytes();
          if (bytes.isEmpty) continue;
          final attempt = await tryParse(bytes);
          if (attempt != null) {
            parsed = attempt;
            recoveredBytes = bytes;
            usedFileFallback = true;
            usedFilePath = path;
            break;
          }
        } catch (error) {
          failures.add(error);
        }
      }
    }

    if (parsed == null) {
      if (failures.isNotEmpty) {
        throw FormatException(
          'Could not open "$name". The saved presentation data is corrupted or unreadable.',
        );
      }
      return null;
    }

    if (recoveredBytes != null && recoveredBytes.isNotEmpty) {
      final needsCache =
          usedFileFallback || !LocalDeckStorage.hasCanonicalContent(id);
      if (needsCache) {
        try {
          await LocalDeckStorage.cacheDeckBytes(id, recoveredBytes);
        } catch (_) {
          // Opening the presentation should still succeed even if the
          // optional recovery cache write fails.
        }
      }
    }

    final deckId = info.id.trim().isNotEmpty ? info.id : id;
    var filePath = info.filePath;
    if (filePath.trim().isEmpty && usedFilePath != null) {
      filePath = usedFilePath;
    }
    return parsed.copyWith(
      id: deckId,
      filePath: filePath,
      lastSavedAt: info.modified,
    );
  }

  /// Send the real PDF rendering of the deck to the OS print dialog.
  static Future<void> print(Presentation presentation) async {
    final Uint8List bytes = await PdfExporter().exportToPdf(
      presentation,
      includeSlideNumbers: true,
    );
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: _displayName(presentation),
    );
  }

  /// Save a PDF the user can keep. Uses SAF on Android so no `content://`
  /// URI is ever converted into a fake file path.
  static Future<String?> exportPdf(Presentation presentation) async {
    final bytes = await PdfExporter().exportToPdf(
      presentation,
      includeSlideNumbers: true,
    );
    if (isMobilePlatform) {
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Save PDF',
        fileName: '${_safeName(presentation)}.pdf',
        mimeType: 'application/pdf',
        bytes: bytes,
        allowedExtensions: ['pdf'],
      );
      return uri?.toString();
    }
    final path = await PdfExporter().savePdf(presentation);
    return path;
  }

  /// Periodic local backup used by File → Options → Autosave.
  static Future<void> backup(Presentation presentation) async {
    final bytes = await PptxWriter().generatePptxBytes(presentation);
    await LocalDeckStorage.saveDeckBytes(
      SavedDeckInfo(
        id: 'autosave_${presentation.id}',
        name: 'AutoSave - ${_displayName(presentation)}',
        modified: DateTime.now(),
        slideCount: presentation.slides.length,
        byteSize: bytes.length,
        status: 'AutoSave',
      ),
      bytes,
    );
  }
}
