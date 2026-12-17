import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_recording.dart';
import '../editor/canvas/slide_preview.dart';

enum RecordingPreviewMode { narration, webcam, combined }

/// Opens a real, timeline-based playback of a slide's recorded narration,
/// webcam clips, or both. Temporary files are deleted when the dialog closes.
Future<void> showRecordingPreviewDialog(
  BuildContext context, {
  required SlideRecording recording,
  required RecordingPreviewMode mode,
  Presentation? presentation,
  Slide? slide,
  String? slideLabel,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => RecordingPreviewDialog(
      recording: recording,
      mode: mode,
      presentation: presentation,
      slide: slide,
      slideLabel: slideLabel,
    ),
  );
}

class RecordingPreviewDialog extends StatefulWidget {
  final SlideRecording recording;
  final RecordingPreviewMode mode;
  final Presentation? presentation;
  final Slide? slide;
  final String? slideLabel;

  const RecordingPreviewDialog({
    super.key,
    required this.recording,
    required this.mode,
    this.presentation,
    this.slide,
    this.slideLabel,
  });

  @override
  State<RecordingPreviewDialog> createState() => _RecordingPreviewDialogState();
}

class _RecordingPreviewDialogState extends State<RecordingPreviewDialog> {
  final Stopwatch _watch = Stopwatch();
  Timer? _ticker;

  Directory? _tempDirectory;
  final List<File> _audioFiles = [];
  final List<File> _videoFiles = [];

  AudioPlayer? _audioPlayer;
  int _audioCursor = 0;

  VideoPlayerController? _videoController;
  int _videoCursor = 0;
  int _videoLoading = 0;
  int _activeVideoIndex = -1;

  bool _preparing = true;
  bool _playing = false;
  bool _finished = false;
  int _baseMs = 0;
  int _positionMs = 0;
  String? _error;
  bool _tornDown = false;

  bool get _playsAudio =>
      widget.mode != RecordingPreviewMode.webcam &&
      widget.recording.hasNarration;

  bool get _playsVideo =>
      widget.mode != RecordingPreviewMode.narration &&
      widget.recording.hasWebcam;

  int get _totalMs {
    var duration = widget.recording.durationMs;
    for (final clip in widget.recording.audioClips) {
      duration = duration < clip.offsetMs + clip.durationMs
          ? clip.offsetMs + clip.durationMs
          : duration;
    }
    for (final clip in widget.recording.webcamClips) {
      duration = duration < clip.offsetMs + clip.durationMs
          ? clip.offsetMs + clip.durationMs
          : duration;
    }
    if (duration <= 0 && (widget.recording.hasMedia)) return 1000;
    return duration;
  }

  String get _title {
    final suffix = widget.slideLabel == null ? '' : ' — ${widget.slideLabel}';
    switch (widget.mode) {
      case RecordingPreviewMode.narration:
        return 'Preview Narration$suffix';
      case RecordingPreviewMode.webcam:
        return 'Preview Camera Recording$suffix';
      case RecordingPreviewMode.combined:
        return 'Replay Slide Recording$suffix';
    }
  }

  @override
  void initState() {
    super.initState();
    _prepareFiles();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _watch.stop();
    unawaited(_teardown());
    super.dispose();
  }

  Future<void> _prepareFiles() async {
    try {
      final base = await getTemporaryDirectory();
      final directory = Directory(
        '${base.path}${Platform.pathSeparator}'
        'ispc_preview_${DateTime.now().microsecondsSinceEpoch}',
      );
      await directory.create(recursive: true);
      _tempDirectory = directory;

      if (_playsAudio) {
        for (var i = 0; i < widget.recording.audioClips.length; i++) {
          final clip = widget.recording.audioClips[i];
          final extension = _safeExtension(clip.extension, 'm4a');
          final file = File(
            '${directory.path}${Platform.pathSeparator}narration_$i.$extension',
          );
          await file.writeAsBytes(clip.bytes, flush: true);
          _audioFiles.add(file);
        }
      }
      if (_playsVideo) {
        for (var i = 0; i < widget.recording.webcamClips.length; i++) {
          final clip = widget.recording.webcamClips[i];
          final extension = _safeExtension(clip.extension, 'mp4');
          final file = File(
            '${directory.path}${Platform.pathSeparator}camera_$i.$extension',
          );
          await file.writeAsBytes(clip.bytes, flush: true);
          _videoFiles.add(file);
        }
      }
      if (!mounted) return;
      setState(() => _preparing = false);
      if (_totalMs <= 0) {
        setState(() {
          _finished = true;
          _error = 'This recording contains no playable media.';
        });
        return;
      }
      _startPlayback();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _finished = true;
        _error = 'The recording could not be prepared for playback. $error';
      });
    }
  }

  String _safeExtension(String value, String fallback) {
    final cleaned = value.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    return cleaned.isEmpty ? fallback : cleaned;
  }

  int get _currentMs => _baseMs + _watch.elapsedMilliseconds;

  void _startPlayback() {
    if (!mounted) return;
    if (_finished) {
      unawaited(_restart());
      return;
    }
    _watch
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
    setState(() => _playing = true);
  }

  void _tick() {
    if (!mounted || !_playing) return;
    final position = _currentMs;
    if (position >= _totalMs) {
      _watch.stop();
      _ticker?.cancel();
      _ticker = null;
      _releaseVideo();
      setState(() {
        _positionMs = _totalMs;
        _playing = false;
        _finished = true;
      });
      return;
    }
    setState(() => _positionMs = position);
    _maybeStartAudio(position);
    _maybeStartVideo(position);
  }

  void _maybeStartAudio(int positionMs) {
    if (!_playsAudio || _audioCursor >= _audioFiles.length) return;
    final clip = widget.recording.audioClips[_audioCursor];
    if (positionMs < clip.offsetMs) return;
    final index = _audioCursor++;
    unawaited(_playAudioClip(index));
  }

  Future<void> _playAudioClip(int index) async {
    if (index >= _audioFiles.length) return;
    try {
      final player = _audioPlayer ??= AudioPlayer();
      await player.stop();
      if (!mounted || !_playing) return;
      await player.play(DeviceFileSource(_audioFiles[index].path));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Narration clip ${index + 1} could not be played. $error';
      });
    }
  }

  void _maybeStartVideo(int positionMs) {
    if (!_playsVideo ||
        _videoCursor >= _videoFiles.length ||
        _videoLoading > 0) {
      return;
    }
    final clip = widget.recording.webcamClips[_videoCursor];
    if (positionMs < clip.offsetMs) return;
    final index = _videoCursor++;
    _videoLoading++;
    unawaited(_loadVideoClip(index));
  }

  Future<void> _loadVideoClip(int index) async {
    VideoPlayerController? controller;
    try {
      controller = VideoPlayerController.file(_videoFiles[index]);
      await controller.initialize();
      if (!mounted || !_playing) {
        await controller.dispose();
        return;
      }
      final previous = _videoController;
      _videoController = controller;
      _activeVideoIndex = index;
      controller.addListener(() => _onVideoValue(controller!));
      await controller.setVolume(0);
      await controller.play();
      if (previous != null) {
        try {
          await previous.dispose();
        } catch (_) {}
      }
      if (mounted) setState(() {});
    } catch (error) {
      try {
        await controller?.dispose();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _error = 'Camera clip ${index + 1} could not be played. $error';
      });
    } finally {
      if (_videoLoading > 0) _videoLoading--;
      if (mounted) setState(() {});
    }
  }

  void _onVideoValue(VideoPlayerController controller) {
    if (!mounted || !identical(controller, _videoController)) return;
    final value = controller.value;
    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration &&
        !value.isPlaying) {
      // Defer disposal until after the value notifier has finished notifying.
      Future<void>.microtask(() {
        if (!mounted || !identical(controller, _videoController)) return;
        _releaseVideo();
      });
    }
  }

  void _releaseVideo() {
    final controller = _videoController;
    _videoController = null;
    _activeVideoIndex = -1;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    if (mounted) setState(() {});
  }

  void _pausePlayback() {
    if (!_playing) return;
    _baseMs = _currentMs;
    _watch.stop();
    _ticker?.cancel();
    _ticker = null;
    if (_baseMs >= _totalMs) {
      _baseMs = _totalMs;
      setState(() {
        _positionMs = _totalMs;
        _playing = false;
        _finished = true;
      });
      return;
    }
    unawaited(_audioPlayer?.pause());
    unawaited(_videoController?.pause());
    setState(() {
      _positionMs = _baseMs;
      _playing = false;
    });
  }

  void _resumePlayback() {
    if (_playing) return;
    if (_finished) {
      unawaited(_restart());
      return;
    }
    _startPlayback();
    unawaited(_audioPlayer?.resume());
    unawaited(_videoController?.play());
  }

  Future<void> _restart() async {
    _ticker?.cancel();
    _ticker = null;
    _watch.stop();
    _baseMs = 0;
    _positionMs = 0;
    _audioCursor = 0;
    _videoCursor = 0;
    try {
      await _audioPlayer?.stop();
    } catch (_) {}
    _releaseVideo();
    if (!mounted) return;
    setState(() {
      _finished = false;
      _error = null;
      _playing = false;
    });
    _startPlayback();
  }

  Future<void> _teardown() async {
    if (_tornDown) return;
    _tornDown = true;
    _ticker?.cancel();
    _ticker = null;
    _watch.stop();
    final player = _audioPlayer;
    _audioPlayer = null;
    final video = _videoController;
    _videoController = null;
    try {
      await player?.dispose();
    } catch (_) {}
    try {
      await video?.dispose();
    } catch (_) {}
    final directory = _tempDirectory;
    _tempDirectory = null;
    if (directory != null) {
      try {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      } catch (_) {}
    }
  }

  String _format(int milliseconds) {
    final totalSeconds = milliseconds ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF1F1F1F);
    const panel = Color(0xFF2B2B2B);
    const accent = Color(0xFFD24726);

    final total = _totalMs;
    final progress = total <= 0 ? 0.0 : (_positionMs / total).clamp(0.0, 1.0);
    final mediaQuery = MediaQuery.of(context);
    final availableHeight = mediaQuery.size.height -
        mediaQuery.viewInsets.bottom -
        mediaQuery.padding.top -
        mediaQuery.padding.bottom -
        24;
    final maxDialogHeight = availableHeight.clamp(280.0, 640.0);
    final compact = mediaQuery.size.width < 640;

    return Dialog(
      backgroundColor: background,
      insetPadding: EdgeInsets.fromLTRB(
        12,
        12 + mediaQuery.padding.top * 0.2,
        12,
        12 + mediaQuery.viewInsets.bottom * 0.0,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: SafeArea(
        minimum: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 960, maxHeight: maxDialogHeight),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF171717),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.play_circle_outline,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Segoe UI',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 18),
                      color: Colors.white70,
                      tooltip: 'Close preview',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: _buildStage(panel),
                ),
              ),
              if (_error != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A1F1A),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFF8A3A2F)),
                  ),
                  child: Text(
                    _error!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFFC9BE),
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                    ),
                  ),
                ),
              Container(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + mediaQuery.padding.bottom * 0.2),
                decoration: const BoxDecoration(
                  color: Color(0xFF171717),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 4,
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (compact)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${_format(_positionMs)} / ${_format(total)}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontFamily: 'Segoe UI',
                                  fontSize: 12,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: _preparing ? null : _restart,
                                icon: const Icon(Icons.replay),
                                color: Colors.white70,
                                tooltip: 'Replay from start',
                              ),
                              Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  onPressed: _preparing
                                      ? null
                                      : (_playing ? _pausePlayback : _resumePlayback),
                                  icon: Icon(
                                    _playing ? Icons.pause : Icons.play_arrow,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                  tooltip: _playing ? 'Pause' : 'Play',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _InfoChip(
                                icon: Icons.mic,
                                label: _playsAudio
                                    ? '${widget.recording.audioClips.length} narration'
                                    : 'No narration',
                                enabled: _playsAudio,
                              ),
                              _InfoChip(
                                icon: Icons.videocam,
                                label: _playsVideo
                                    ? '${widget.recording.webcamClips.length} camera'
                                    : 'No camera',
                                enabled: _playsVideo,
                              ),
                            ],
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Text(
                            '${_format(_positionMs)} / ${_format(total)}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontFamily: 'Segoe UI',
                              fontSize: 12,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: _preparing ? null : _restart,
                            icon: const Icon(Icons.replay),
                            color: Colors.white70,
                            tooltip: 'Replay from start',
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              onPressed: _preparing
                                  ? null
                                  : (_playing ? _pausePlayback : _resumePlayback),
                              icon: Icon(
                                _playing ? Icons.pause : Icons.play_arrow,
                                color: Colors.white,
                                size: 26,
                              ),
                              tooltip: _playing ? 'Pause' : 'Play',
                            ),
                          ),
                          const Spacer(),
                          _InfoChip(
                            icon: Icons.mic,
                            label: _playsAudio
                                ? '${widget.recording.audioClips.length} narration'
                                : 'No narration',
                            enabled: _playsAudio,
                          ),
                          const SizedBox(width: 8),
                          _InfoChip(
                            icon: Icons.videocam,
                            label: _playsVideo
                                ? '${widget.recording.webcamClips.length} camera'
                                : 'No camera',
                            enabled: _playsVideo,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStage(Color panel) {
    if (_preparing) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFD24726)),
      );
    }

    final slide = widget.slide;
    final presentation = widget.presentation;
    final showSlide =
        presentation != null &&
        slide != null &&
        widget.mode != RecordingPreviewMode.webcam;

    if (showSlide) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: Colors.black,
            padding: const EdgeInsets.all(8),
            child: Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 800,
                  height: 600,
                  child: SlidePreview(
                    presentation: presentation,
                    slide: slide,
                    showPlaceholders: false,
                  ),
                ),
              ),
            ),
          ),
          if (_playsVideo)
            Positioned(right: 18, bottom: 18, child: _buildCameraOverlay()),
        ],
      );
    }

    if (_playsVideo) {
      return Container(
        color: Colors.black,
        child: Center(child: _buildVideoSurface(large: true)),
      );
    }

    return Container(
      color: panel,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _playsAudio ? Icons.graphic_eq : Icons.mic_off,
              size: 52,
              color: Colors.white38,
            ),
            const SizedBox(height: 10),
            Text(
              _error ?? 'No playable media in this recording.',
              style: const TextStyle(
                color: Colors.white60,
                fontFamily: 'Segoe UI',
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraOverlay() {
    final size = MediaQuery.sizeOf(context);
    final width = (size.width * 0.28).clamp(120.0, 260.0);
    final height = width * 0.65;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 16, spreadRadius: 1),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _buildVideoSurface(large: false),
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam, color: Colors.white, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    _activeVideoIndex >= 0 && _playing
                        ? 'Camera'
                        : 'Camera clip',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoSurface({required bool large}) {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: Icon(
            _videoLoading > 0 ? Icons.hourglass_top : Icons.videocam_off,
            size: large ? 52 : 26,
            color: Colors.white24,
          ),
        ),
      );
    }
    final ratio = controller.value.aspectRatio <= 0
        ? 16 / 9
        : controller.value.aspectRatio;
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: ratio * 300,
        height: 300,
        child: VideoPlayer(controller),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: enabled ? const Color(0xFF3A3A3A) : const Color(0xFF262626),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: enabled ? Colors.white70 : Colors.white24,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: enabled ? Colors.white70 : Colors.white30,
              fontFamily: 'Segoe UI',
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
