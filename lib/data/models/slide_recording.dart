import 'dart:convert';
import 'dart:typed_data';

/// One captured media segment (narration or webcam) belonging to a slide.
///
/// A slide can have several audio and camera segments because the user may
/// pause, toggle a device, or change the input device while recording. Keeping
/// separate clips preserves every byte without requiring a native media muxer.
class RecordedMediaClip {
  final Uint8List bytes;

  /// Container/extension returned by the platform recorder (`m4a`, `mp4`).
  final String extension;

  /// Length of this clip in milliseconds.
  final int durationMs;

  /// Offset from the start of the slide where this clip was captured.
  final int offsetMs;

  const RecordedMediaClip({
    required this.bytes,
    required this.extension,
    required this.durationMs,
    required this.offsetMs,
  });

  bool get isEmpty => bytes.isEmpty;

  Map<String, Object?> toJson() => {
    'data': base64Encode(bytes),
    'extension': extension,
    'durationMs': durationMs,
    'offsetMs': offsetMs,
  };

  static RecordedMediaClip? fromJson(Object? value) {
    if (value is! Map) return null;
    try {
      final map = Map<String, Object?>.from(value);
      final encoded = map['data']?.toString() ?? '';
      if (encoded.isEmpty) return null;
      final bytes = base64Decode(encoded);
      if (bytes.isEmpty) return null;
      final extension = (map['extension']?.toString() ?? 'm4a')
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
          .toLowerCase();
      final duration = map['durationMs'];
      final offset = map['offsetMs'];
      return RecordedMediaClip(
        bytes: bytes,
        extension: extension.isEmpty ? 'm4a' : extension,
        durationMs: duration is num
            ? duration.toInt().clamp(0, 24 * 60 * 60 * 1000)
            : 0,
        offsetMs: offset is num
            ? offset.toInt().clamp(0, 24 * 60 * 60 * 1000)
            : 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// All narration/webcam content and timing captured for one slide.
class SlideRecording {
  final List<RecordedMediaClip> audioClips;
  final List<RecordedMediaClip> webcamClips;

  /// Time the slide was recorded, excluding paused time.
  final int durationMs;
  final DateTime recordedAt;

  const SlideRecording({
    this.audioClips = const [],
    this.webcamClips = const [],
    required this.durationMs,
    required this.recordedAt,
  });

  bool get hasNarration => audioClips.isNotEmpty;
  bool get hasWebcam => webcamClips.isNotEmpty;
  bool get hasMedia => hasNarration || hasWebcam;

  int get byteSize =>
      audioClips.fold<int>(0, (sum, clip) => sum + clip.bytes.length) +
      webcamClips.fold<int>(0, (sum, clip) => sum + clip.bytes.length);

  Map<String, Object?> toJson() => {
    'audioClips': audioClips.map((clip) => clip.toJson()).toList(),
    'webcamClips': webcamClips.map((clip) => clip.toJson()).toList(),
    'durationMs': durationMs,
    'recordedAt': recordedAt.toIso8601String(),
  };

  static SlideRecording? fromJson(Object? value) {
    if (value is! Map) return null;
    try {
      final map = Map<String, Object?>.from(value);
      final audio = _clipsFrom(map['audioClips']);
      final webcam = _clipsFrom(map['webcamClips']);
      if (audio.isEmpty && webcam.isEmpty) return null;

      final rawDuration = map['durationMs'];
      final rawDate = DateTime.tryParse(map['recordedAt']?.toString() ?? '');
      return SlideRecording(
        audioClips: audio,
        webcamClips: webcam,
        durationMs: rawDuration is num
            ? rawDuration.toInt().clamp(0, 24 * 60 * 60 * 1000)
            : 0,
        recordedAt: rawDate ?? DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  static List<RecordedMediaClip> _clipsFrom(Object? value) {
    if (value is! List) return const [];
    return value
        .map(RecordedMediaClip.fromJson)
        .whereType<RecordedMediaClip>()
        .toList(growable: false);
  }
}
