import '../data/models/presentation.dart';
import '../data/models/slide.dart';
import '../data/models/slide_element.dart';

// ---------------------------------------------------------------------------
// ImageIssue — describes a large image element and potential savings.
// ---------------------------------------------------------------------------
class ImageIssue {
  final String elementId;
  final int originalBytes;
  final int compressedBytes;

  const ImageIssue({
    required this.elementId,
    required this.originalBytes,
    required this.compressedBytes,
  });

  int get savingsBytes => originalBytes - compressedBytes;
}

// ---------------------------------------------------------------------------
// DeckAnalysis — result returned by DeckOptimizerService.analyze().
// ---------------------------------------------------------------------------
class DeckAnalysis {
  /// Estimated total size in bytes.
  final int totalBytes;

  /// 0-based indices of slides that are exact duplicates of an earlier slide
  /// (texts of all elements match). Only the later duplicate is listed.
  final List<int> duplicateSlideIndices;

  /// Media asset IDs that are referenced nowhere (TBD — empty for now).
  final List<String> unusedMediaIds;

  /// Image elements exceeding a size threshold (TBD — empty for now).
  final List<ImageIssue> largeImages;

  /// Estimated bytes that can be recovered by applying all optimisations.
  final int estimatedSavingsBytes;

  /// Total number of slides in the presentation.
  final int slideCount;

  const DeckAnalysis({
    required this.totalBytes,
    required this.duplicateSlideIndices,
    required this.unusedMediaIds,
    required this.largeImages,
    required this.estimatedSavingsBytes,
    required this.slideCount,
  });

  // -------------------------------------------------------------------------
  // Formatters
  // -------------------------------------------------------------------------

  /// Formats [bytes] as a human-readable string (KB or MB).
  static String _fmt(int bytes) {
    if (bytes >= 1024 * 1024) {
      final mb = bytes / (1024 * 1024);
      return '${mb.toStringAsFixed(1)} MB';
    }
    final kb = bytes / 1024;
    return '${kb.toStringAsFixed(1)} KB';
  }

  /// Human-readable total deck size (e.g. "2.4 MB").
  String get formattedSize => _fmt(totalBytes);

  /// Human-readable estimated savings (e.g. "820 KB").
  String get formattedSavings => _fmt(estimatedSavingsBytes);
}

// ---------------------------------------------------------------------------
// DeckOptimizerService
// ---------------------------------------------------------------------------
class DeckOptimizerService {
  const DeckOptimizerService();

  // -------------------------------------------------------------------------
  // analyze
  // -------------------------------------------------------------------------
  Future<DeckAnalysis> analyze(Presentation presentation) async {
    // Simulate async work (e.g. scanning a large presentation from disk).
    await Future<void>.delayed(const Duration(milliseconds: 600));

    final slides = presentation.slides;
    int totalBytes = 0;

    // ---- Byte estimation ------------------------------------------------
    for (final slide in slides) {
      bool hasOnlyPlaceholders = slide.elements.every((e) => e.isPlaceholder);

      if (hasOnlyPlaceholders || slide.elements.isEmpty) {
        // Blank / placeholder-only slide ≈ 50 KB
        totalBytes += 50 * 1024;
      } else {
        for (final el in slide.elements) {
          switch (el.type) {
            case SlideElementType.text:
              // Each character ≈ 2 bytes
              totalBytes += el.text.length * 2;
              // Minimum 1 KB overhead per text box
              totalBytes += 1024;
              break;
            case SlideElementType.shape:
              // Each shape ≈ 10 KB
              totalBytes += 10 * 1024;
              break;
            case SlideElementType.image:
              // Each image ≈ 10 KB (placeholder — real images tracked via media)
              totalBytes += 10 * 1024;
              break;
            case SlideElementType.table:
              // Each table ≈ 10 KB + text
              totalBytes += 10 * 1024 + el.text.length * 2;
              break;
            default:
              // Audio, video, charts, SmartArt, icons and 3D objects.
              totalBytes += 10 * 1024;
              break;
          }
        }
      }
    }

    // ---- Duplicate detection --------------------------------------------
    // Two slides are duplicates if the sorted set of their element texts
    // matches exactly. We keep the first occurrence and flag the rest.
    final List<int> duplicateIndices = [];
    final Map<String, int> seenSignatures = {};

    for (int i = 0; i < slides.length; i++) {
      final sig = _slideSignature(slides[i]);
      if (seenSignatures.containsKey(sig)) {
        duplicateIndices.add(i);
      } else {
        seenSignatures[sig] = i;
      }
    }

    // ---- Savings estimate -----------------------------------------------
    // Each duplicate slide is estimated at 50 KB minimum savings.
    int savingsBytes = 0;
    for (final idx in duplicateIndices) {
      final slide = slides[idx];
      bool hasOnlyPlaceholders = slide.elements.every((e) => e.isPlaceholder);
      if (hasOnlyPlaceholders || slide.elements.isEmpty) {
        savingsBytes += 50 * 1024;
      } else {
        int slideBytes = 0;
        for (final el in slide.elements) {
          slideBytes += el.text.length * 2 + 1024;
        }
        savingsBytes += slideBytes > 0 ? slideBytes : 50 * 1024;
      }
    }

    return DeckAnalysis(
      totalBytes: totalBytes,
      duplicateSlideIndices: duplicateIndices,
      unusedMediaIds: const [],
      largeImages: const [],
      estimatedSavingsBytes: savingsBytes,
      slideCount: slides.length,
    );
  }

  // -------------------------------------------------------------------------
  // optimize
  // -------------------------------------------------------------------------
  Future<Presentation> optimize(
    Presentation presentation,
    DeckAnalysis analysis, {
    bool removeDuplicates = true,
    bool compressImages = true,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));

    List<Slide> slides = List<Slide>.from(presentation.slides);

    if (removeDuplicates && analysis.duplicateSlideIndices.isNotEmpty) {
      // Remove duplicates in reverse order to preserve earlier indices.
      final sortedDesc = List<int>.from(analysis.duplicateSlideIndices)
        ..sort((a, b) => b.compareTo(a));

      for (final idx in sortedDesc) {
        if (idx >= 0 && idx < slides.length) {
          slides.removeAt(idx);
        }
      }

      // Re-index slides.
      for (int i = 0; i < slides.length; i++) {
        slides[i] = slides[i].copyWith(index: i + 1);
      }
    }

    // compressImages: TBD — image data not stored in the model yet.
    // No-op for now; hook is in place for when media storage is added.

    return presentation.copyWith(slides: slides);
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  /// Produces a canonical string that uniquely represents a slide's content.
  ///
  /// Two slides with the same signature are considered duplicates.
  String _slideSignature(Slide slide) {
    // Collect all non-placeholder texts, sort for order-independence.
    final texts =
        slide.elements
            .where((e) => !e.isPlaceholder)
            .map((e) => '${e.type.name}:${e.text.trim()}')
            .toList()
          ..sort();
    return texts.join('|');
  }
}
