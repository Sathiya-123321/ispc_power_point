import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_layout.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_recording.dart';
import '../../services/document_service.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/recording_session_controller.dart';
import '../editor/canvas/slide_preview.dart';
import 'recording_preview_dialog.dart';

const Color _kBackground = Color(0xFF1B1B1B);
const Color _kPanel = Color(0xFF252525);
const Color _kPanelRaised = Color(0xFF2E2E2E);
const Color _kBorder = Color(0xFF3A3A3A);
const Color _kText = Colors.white;
const Color _kMuted = Color(0xFFAAAAAA);
const Color _kAccent = Color(0xFFD24726);
const Color _kBlue = Color(0xFF4A9EFF);
const Color _kGreen = Color(0xFF5BB974);

/// Full-screen Record workspace: live slide stage, camera preview, capture
/// controls, device tools, per-slide previews and export/save actions.
class RecordStudioScreen extends ConsumerStatefulWidget {
  final int initialSlideIndex;
  final bool autoStart;
  final bool fromBeginning;

  const RecordStudioScreen({
    super.key,
    this.initialSlideIndex = 0,
    this.autoStart = false,
    this.fromBeginning = false,
  });

  @override
  ConsumerState<RecordStudioScreen> createState() => _RecordStudioScreenState();
}

class _RecordStudioScreenState extends ConsumerState<RecordStudioScreen> {
  final FocusNode _focusNode = FocusNode();
  bool _closing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    if (!mounted) return;
    final notifier = ref.read(recordingSessionProvider.notifier);
    await notifier.prepare(slideIndex: widget.initialSlideIndex);
    if (!mounted) return;
    ref
        .read(editorControllerProvider.notifier)
        .selectSlide(widget.initialSlideIndex);
    if (widget.autoStart) {
      await notifier.start(fromBeginning: widget.fromBeginning);
    }
    if (mounted) _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    // The close button disposes the session explicitly. This fallback covers
    // route pops performed by the platform.
    unawaited(_disposeSessionQuietly());
    super.dispose();
  }

  Future<void> _disposeSessionQuietly() async {
    try {
      await ref.read(recordingSessionProvider.notifier).disposeSession();
    } catch (_) {}
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  Future<void> _startRecording({bool fromBeginning = false}) async {
    if (_closing) return;
    await ref
        .read(recordingSessionProvider.notifier)
        .start(fromBeginning: fromBeginning);
  }

  Future<void> _pauseRecording() async {
    await ref.read(recordingSessionProvider.notifier).pause();
  }

  Future<void> _resumeRecording() async {
    await ref.read(recordingSessionProvider.notifier).resume();
  }

  Future<void> _stopRecording() async {
    final session = ref.read(recordingSessionProvider);
    if (!session.active) return;
    final index = session.slideIndex;
    await ref.read(recordingSessionProvider.notifier).stop();
    if (!mounted) return;
    final slides = ref.read(presentationControllerProvider).slides;
    final hasMedia =
        index >= 0 && index < slides.length && slides[index].hasRecording;
    _showToast(
      hasMedia
          ? 'Recording saved to slide ${index + 1}.'
          : 'Timing saved for slide ${index + 1}.',
    );
  }

  Future<void> _handleClose() async {
    if (_closing) return;
    final session = ref.read(recordingSessionProvider);
    if (session.active) {
      final action = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Stop recording?'),
          content: const Text(
            'Stopping saves the narration, webcam clips and timings captured '
            'so far.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('keep'),
              child: const Text('Keep recording'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop('stop'),
              child: const Text('Stop and close'),
            ),
          ],
        ),
      );
      if (action != 'stop') return;
      await ref.read(recordingSessionProvider.notifier).stop();
    }
    if (!mounted) return;
    _closing = true;
    final index = ref.read(recordingSessionProvider).slideIndex;
    ref.read(editorControllerProvider.notifier).selectSlide(index);
    await ref.read(recordingSessionProvider.notifier).disposeSession();
    if (!mounted) return;
    context.go('/editor');
  }

  Future<void> _savePresentation() async {
    if (_saving) return;
    final session = ref.read(recordingSessionProvider);
    if (session.active) {
      _showToast('Stop recording before saving the presentation.');
      return;
    }
    setState(() => _saving = true);
    try {
      final presentation = ref.read(presentationControllerProvider);
      final saved = await DocumentService.save(presentation);
      if (saved != null) {
        ref.read(presentationControllerProvider.notifier).markSaved(saved);
        _showToast('Presentation saved with narration and timings.');
      }
    } catch (error) {
      _showToast('The presentation could not be saved. $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _preview(RecordingPreviewMode mode) async {
    final presentation = ref.read(presentationControllerProvider);
    final session = ref.read(recordingSessionProvider);
    if (session.active) {
      _showToast('Stop recording before previewing this slide.');
      return;
    }
    final index = session.slideIndex;
    if (index < 0 || index >= presentation.slides.length) return;
    final slide = presentation.slides[index];
    final recording = slide.recording;
    if (recording == null) return;
    if (mode == RecordingPreviewMode.narration && !recording.hasNarration) {
      _showToast('This slide has no narration.');
      return;
    }
    if (mode == RecordingPreviewMode.webcam && !recording.hasWebcam) {
      _showToast('This slide has no camera recording.');
      return;
    }
    await showRecordingPreviewDialog(
      context,
      recording: recording,
      mode: mode,
      presentation: presentation,
      slide: slide,
      slideLabel: 'Slide ${index + 1}',
    );
  }

  Future<void> _deleteCurrentRecording() async {
    final session = ref.read(recordingSessionProvider);
    if (session.active) return;
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) return;
    final index = session.slideIndex.clamp(0, presentation.slides.length - 1);
    final slide = presentation.slides[index];
    if (slide.recording == null && slide.rehearsedDurationMs == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete recording for slide ${index + 1}?'),
        content: const Text(
          'The narration, camera clips and recorded timing for this slide '
          'will be removed from the presentation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref
        .read(presentationControllerProvider.notifier)
        .clearSlideRecording(index);
    _showToast('Recording deleted from slide ${index + 1}.');
  }

  Future<void> _clearAllRecordings() async {
    final session = ref.read(recordingSessionProvider);
    if (session.active) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all recordings?'),
        content: const Text(
          'Narration, camera clips and timings will be removed from every '
          'slide. Slide content is not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref.read(presentationControllerProvider.notifier).clearAllRecordings();
    _showToast('All recordings were cleared.');
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final key = event.logicalKey;
    final notifier = ref.read(recordingSessionProvider.notifier);
    final session = ref.read(recordingSessionProvider);
    if (key == LogicalKeyboardKey.escape) {
      unawaited(_handleClose());
    } else if (key == LogicalKeyboardKey.space) {
      if (session.active && !session.paused) {
        unawaited(notifier.pause());
      } else if (session.active && session.paused) {
        unawaited(notifier.resume());
      } else if (!session.busy) {
        unawaited(notifier.start());
      }
    } else if (key == LogicalKeyboardKey.arrowRight) {
      unawaited(notifier.nextSlide());
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      unawaited(notifier.previousSlide());
    }
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final session = ref.watch(recordingSessionProvider);
    final slides = presentation.slides;
    final index = slides.isEmpty
        ? 0
        : session.slideIndex.clamp(0, slides.length - 1);
    final slide = slides.isEmpty ? null : slides[index];
    final mobile = useMobileLayout(context);

    final Widget body;
    if (mobile) {
      body = SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Phones in landscape (and split-screen windows) do not have enough
            // vertical space for the full-size chrome. Compact the fixed
            // sections instead of letting the stage column overflow.
            final compact = constraints.maxHeight < 620;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(
                  presentation,
                  session,
                  mobile: true,
                  compact: compact,
                ),
                Expanded(
                  child: _buildStage(
                    presentation,
                    session,
                    slide,
                    index,
                    compact: compact,
                  ),
                ),
                _buildMobileFilmstrip(
                  presentation,
                  session,
                  index,
                  compact: compact,
                ),
                _buildMobileTransport(
                  presentation,
                  session,
                  slide,
                  index,
                  compact: compact,
                ),
              ],
            );
          },
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTopBar(presentation, session),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFilmstrip(presentation, session, index),
                Expanded(
                  child: _buildStage(presentation, session, slide, index),
                ),
                _buildToolsPanel(presentation, session, slide, index),
              ],
            ),
          ),
          _buildTransport(presentation, session, slide, index),
        ],
      );
    }

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_handleClose());
      },
      child: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: Scaffold(backgroundColor: _kBackground, body: body),
      ),
    );
  }

  // ── Top bar ────────────────────────────────────────────────────────────────

  Widget _buildTopBar(
    Presentation presentation,
    RecordingSessionState session, {
    bool mobile = false,
    bool compact = false,
  }) {
    final title = presentation.title.replaceAll(' - ISPC POWER POINT', '');

    if (mobile) {
      return Container(
        height: compact ? 48 : 52,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(
          color: Color(0xFF141414),
          border: Border(bottom: BorderSide(color: _kBorder)),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: _kAccent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.videocam, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title.isEmpty ? 'Record' : title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _kText,
                  fontFamily: 'Segoe UI',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _StatusPill(session: session),
            if (_saving)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _kAccent,
                  ),
                ),
              ),
            IconButton(
              onPressed: session.active || _saving ? null : _savePresentation,
              icon: const Icon(Icons.save_outlined, size: 20),
              color: Colors.white70,
              disabledColor: Colors.white24,
              tooltip: 'Save presentation',
            ),
            IconButton(
              onPressed: _handleClose,
              icon: const Icon(Icons.close, size: 20),
              color: Colors.white70,
              tooltip: 'Close Record Studio',
            ),
          ],
        ),
      );
    }

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF141414),
        border: Border(bottom: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _kAccent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.videocam, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Text(
            'Record',
            style: TextStyle(
              color: _kText,
              fontFamily: 'Segoe UI',
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 14),
          Container(width: 1, height: 22, color: _kBorder),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title.isEmpty ? 'Untitled presentation' : title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _kMuted,
                fontFamily: 'Segoe UI',
                fontSize: 12,
              ),
            ),
          ),
          _StatusPill(session: session),
          const SizedBox(width: 12),
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _kAccent,
                ),
              ),
            ),
          TextButton.icon(
            onPressed: session.active || _saving ? null : _savePresentation,
            icon: const Icon(Icons.save_outlined, size: 16),
            label: const Text('Save'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white70,
              disabledForegroundColor: Colors.white24,
              textStyle: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: _handleClose,
            icon: const Icon(Icons.close, size: 20),
            color: Colors.white70,
            tooltip: 'Close Record Studio',
          ),
        ],
      ),
    );
  }

  // ── Filmstrip ──────────────────────────────────────────────────────────────

  Widget _buildFilmstrip(
    Presentation presentation,
    RecordingSessionState session,
    int currentIndex,
  ) {
    final slides = presentation.slides;
    return Container(
      width: 158,
      decoration: const BoxDecoration(
        color: Color(0xFF171717),
        border: Border(right: BorderSide(color: _kBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Text(
              'SLIDES',
              style: TextStyle(
                color: _kMuted,
                fontFamily: 'Segoe UI',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              itemCount: slides.length,
              itemBuilder: (context, index) {
                final slide = slides[index];
                final isCurrent = index == currentIndex;
                final isLive = session.active && index == currentIndex;
                final hasNarration = slide.recording?.hasNarration == true;
                final hasCamera = slide.recording?.hasWebcam == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Tooltip(
                    message: 'Slide ${index + 1}',
                    child: InkWell(
                      onTap: () => ref
                          .read(recordingSessionProvider.notifier)
                          .goToSlide(index),
                      borderRadius: BorderRadius.circular(4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isCurrent ? _kBlue : Colors.white12,
                                width: isCurrent ? 2 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: AspectRatio(
                              aspectRatio: 4 / 3,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  FittedBox(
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
                                  Positioned(
                                    left: 5,
                                    top: 3,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'Segoe UI',
                                        fontSize: 10,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (isLive)
                                    const Positioned(
                                      right: 5,
                                      top: 5,
                                      child: _RecordingDot(size: 8),
                                    ),
                                  if (hasNarration || hasCamera)
                                    Positioned(
                                      right: 4,
                                      bottom: 4,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (hasNarration)
                                            const Icon(
                                              Icons.mic,
                                              size: 11,
                                              color: _kGreen,
                                            ),
                                          if (hasCamera) ...[
                                            const SizedBox(width: 2),
                                            const Icon(
                                              Icons.videocam,
                                              size: 11,
                                              color: _kBlue,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Horizontal, touch-sized filmstrip used on phones.
  Widget _buildMobileFilmstrip(
    Presentation presentation,
    RecordingSessionState session,
    int currentIndex, {
    bool compact = false,
  }) {
    final slides = presentation.slides;
    return Container(
      height: compact ? 64 : 86,
      decoration: const BoxDecoration(
        color: Color(0xFF171717),
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: compact
            ? const EdgeInsets.fromLTRB(8, 6, 8, 6)
            : const EdgeInsets.fromLTRB(10, 8, 10, 8),
        itemCount: slides.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final slide = slides[index];
          final isCurrent = index == currentIndex;
          final isLive = session.active && index == currentIndex;
          final hasNarration = slide.recording?.hasNarration == true;
          final hasCamera = slide.recording?.hasWebcam == true;
          return SizedBox(
            width: compact ? 76 : 96,
            child: InkWell(
              onTap: () =>
                  ref.read(recordingSessionProvider.notifier).goToSlide(index),
              borderRadius: BorderRadius.circular(4),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isCurrent ? _kBlue : Colors.white12,
                    width: isCurrent ? 2 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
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
                    Positioned(
                      left: 5,
                      top: 3,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Segoe UI',
                          fontSize: 10,
                          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                        ),
                      ),
                    ),
                    if (isLive)
                      const Positioned(
                        right: 5,
                        top: 5,
                        child: _RecordingDot(size: 7),
                      ),
                    if (hasNarration || hasCamera)
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasNarration)
                              const Icon(Icons.mic, size: 10, color: _kGreen),
                            if (hasCamera) ...[
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.videocam,
                                size: 10,
                                color: _kBlue,
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Stage ──────────────────────────────────────────────────────────────────

  Widget _buildStage(
    Presentation presentation,
    RecordingSessionState session,
    Slide? slide,
    int index, {
    bool compact = false,
  }) {
    final mobile = useMobileLayout(context);
    return Padding(
      padding: mobile
          ? compact
                ? const EdgeInsets.fromLTRB(6, 4, 6, 4)
                : const EdgeInsets.fromLTRB(10, 8, 10, 6)
          : const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (session.error != null) _buildErrorBanner(session),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: session.isRecording ? _kAccent : Colors.white12,
                      width: session.isRecording ? 2 : 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (slide == null)
                        const Center(
                          child: Text(
                            'There are no slides to record.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      else
                        FittedBox(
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
                      Positioned(
                        left: 14,
                        top: 14,
                        child: _StageStatus(session: session),
                      ),
                      Positioned(
                        right: 14,
                        top: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Slide ${index + 1} of ${presentation.slides.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Segoe UI',
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: _buildCameraOverlay(session, compact: compact),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: compact
                ? 4
                : mobile
                ? 10
                : 14,
          ),
          _buildStageInfo(session, slide, index, compact: compact),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(RecordingSessionState session) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF4A1F1A),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF8A3A2F)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFFFC9BE),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              session.error!,
              style: const TextStyle(
                color: Color(0xFFFFC9BE),
                fontFamily: 'Segoe UI',
                fontSize: 11,
              ),
            ),
          ),
          IconButton(
            onPressed: ref.read(recordingSessionProvider.notifier).clearError,
            icon: const Icon(Icons.close, size: 15),
            color: const Color(0xFFFFC9BE),
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }

  Widget _buildCameraOverlay(
    RecordingSessionState session, {
    bool compact = false,
  }) {
    final controller = session.cameraController;
    final mobile = useMobileLayout(context);
    final width = mobile ? (compact ? 104.0 : 132.0) : 248.0;
    final height = mobile ? (compact ? 70.0 : 88.0) : 164.0;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF101010),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: session.cameraEnabled ? Colors.white24 : Colors.white12,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!session.cameraEnabled)
            const _CameraPlaceholder(
              icon: Icons.videocam_off_outlined,
              label: 'Camera is off',
            )
          else if (controller == null || !controller.value.isInitialized)
            const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white38,
                ),
              ),
            )
          else
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: 248,
                height: 164,
                child: CameraPreview(controller),
              ),
            ),
          if (session.cameraEnabled)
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
                    if (session.isRecording && session.cameraEnabled)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: _RecordingDot(size: 6),
                      ),
                    const Icon(Icons.videocam, color: Colors.white, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      session.cameraEnabled ? 'Camera' : 'Camera off',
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

  Widget _buildStageInfo(
    RecordingSessionState session,
    Slide? slide,
    int index, {
    bool compact = false,
  }) {
    final recording = slide?.recording;
    final duration = recording?.durationMs ?? slide?.rehearsedDurationMs ?? 0;
    final clipCount =
        (recording?.audioClips.length ?? 0) +
        (recording?.webcamClips.length ?? 0);
    final statusText = recording != null
        ? 'Recorded ${_formatDuration(duration)} · $clipCount clips'
        : slide?.rehearsedDurationMs != null
        ? 'Timing ${_formatDuration(slide!.rehearsedDurationMs!)}'
        : 'No recording on this slide';

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Slide ${index + 1}',
          style: const TextStyle(
            color: _kText,
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          statusText,
          style: const TextStyle(
            color: _kMuted,
            fontFamily: 'Segoe UI',
            fontSize: 11,
          ),
        ),
      ],
    );

    final counterPills = <Widget>[
      _CounterPill(
        label: 'Narration',
        value: recording?.hasNarration == true
            ? '${recording!.audioClips.length}'
            : '—',
        icon: Icons.mic,
        active: recording?.hasNarration == true,
      ),
      _CounterPill(
        label: 'Camera',
        value: recording?.hasWebcam == true
            ? '${recording!.webcamClips.length}'
            : '—',
        icon: Icons.videocam,
        active: recording?.hasWebcam == true,
      ),
      _CounterPill(
        label: session.active ? 'Live clip' : 'Segments',
        value: '${session.currentAudioClips + session.currentWebcamClips}',
        icon: Icons.grain,
        active: session.active,
      ),
    ];

    if (useMobileLayout(context)) {
      // A fixed-height, horizontally scrollable strip keeps the stage stable
      // on short screens (landscape phones) while keeping every counter
      // reachable. The previous wrapping column could grow and overflow the
      // bottom transport area.
      return SizedBox(
        height: compact ? 30 : 34,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                'Slide ${index + 1}',
                style: TextStyle(
                  color: _kText,
                  fontFamily: 'Segoe UI',
                  fontSize: compact ? 12 : 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                statusText,
                style: TextStyle(
                  color: _kMuted,
                  fontFamily: 'Segoe UI',
                  fontSize: compact ? 10 : 11,
                ),
              ),
              const SizedBox(width: 12),
              for (var i = 0; i < counterPills.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                counterPills[i],
              ],
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        titleBlock,
        const Spacer(),
        for (var i = 0; i < counterPills.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          counterPills[i],
        ],
      ],
    );
  }

  // ── Tools panel ────────────────────────────────────────────────────────────

  Widget _buildToolsPanel(
    Presentation presentation,
    RecordingSessionState session,
    Slide? slide,
    int index, {
    bool mobile = false,
  }) {
    final recording = slide?.recording;
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader('Recording Tools'),
          const SizedBox(height: 4),
          _DeviceCard(
            icon: session.micEnabled ? Icons.mic : Icons.mic_off,
            iconColor: session.micEnabled ? _kGreen : _kMuted,
            title: 'Microphone',
            subtitle: session.micAvailable
                ? session.microphoneLabel
                : 'No microphone detected',
            switchValue: session.micEnabled,
            switchEnabled: session.micAvailable && !session.busy,
            onChanged: (value) => ref
                .read(recordingSessionProvider.notifier)
                .setMicEnabled(value),
            trailing: session.microphones.isEmpty
                ? IconButton(
                    onPressed: session.busy || session.active
                        ? null
                        : () => ref
                              .read(recordingSessionProvider.notifier)
                              .refreshDevices(),
                    icon: const Icon(Icons.refresh, size: 16),
                    color: _kMuted,
                    tooltip: 'Refresh devices',
                  )
                : null,
          ),
          if (session.microphones.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _DeviceDropdown(
                icon: Icons.keyboard_arrow_down,
                value: session.selectedMicrophoneId,
                hint: 'Default microphone',
                items: session.microphones
                    .map(
                      (device) => DropdownMenuItem<String>(
                        value: device.id,
                        child: Text(
                          device.label.trim().isEmpty
                              ? 'Microphone ${device.id}'
                              : device.label.trim(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: session.busy
                    ? null
                    : (value) => ref
                          .read(recordingSessionProvider.notifier)
                          .selectMicrophone(value),
              ),
            ),
          const SizedBox(height: 10),
          _DeviceCard(
            icon: session.cameraEnabled ? Icons.videocam : Icons.videocam_off,
            iconColor: session.cameraEnabled ? _kBlue : _kMuted,
            title: 'Camera',
            subtitle: session.cameraAvailable
                ? session.cameraLabel
                : 'No camera detected',
            switchValue: session.cameraEnabled,
            switchEnabled:
                (session.cameraAvailable || session.cameraEnabled) &&
                !session.cameraBusy &&
                !session.busy,
            onChanged: (value) => ref
                .read(recordingSessionProvider.notifier)
                .setCameraEnabled(value),
            trailing: session.cameraBusy
                ? const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _kMuted,
                      ),
                    ),
                  )
                : null,
          ),
          if (session.cameras.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _DeviceDropdown(
                icon: Icons.keyboard_arrow_down,
                value: session.selectedCameraName,
                hint: 'Default camera',
                items: session.cameras
                    .map(
                      (camera) => DropdownMenuItem<String>(
                        value: camera.name,
                        child: Text(
                          camera.name.trim().isEmpty
                              ? 'Camera'
                              : camera.name.trim(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: session.cameraBusy
                    ? null
                    : (value) {
                        if (value != null) {
                          ref
                              .read(recordingSessionProvider.notifier)
                              .selectCamera(value);
                        }
                      },
              ),
            ),
          const SizedBox(height: 16),
          _sectionHeader('Input Level'),
          const SizedBox(height: 8),
          _AudioMeter(
            value: session.amplitude,
            db: session.amplitudeDb,
            live: session.isRecording && session.micEnabled,
          ),
          const SizedBox(height: 8),
          Text(
            session.micEnabled
                ? 'Speak normally — the meter shows real microphone input.'
                : 'Microphone is off. Narration is not being captured.',
            style: const TextStyle(
              color: _kMuted,
              fontFamily: 'Segoe UI',
              fontSize: 10,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          _sectionHeader('Timing'),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 16, color: _kGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Slide timings are saved automatically when each slide '
                  'finishes recording.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionHeader('Preview & Playback'),
          const SizedBox(height: 8),
          _RecordingSummary(recording: recording, index: index),
          const SizedBox(height: 10),
          _PanelAction(
            icon: Icons.volume_up_outlined,
            label: 'Preview narration',
            enabled: !session.active && recording?.hasNarration == true,
            onPressed: () => _preview(RecordingPreviewMode.narration),
          ),
          _PanelAction(
            icon: Icons.videocam_outlined,
            label: 'Preview camera',
            enabled: !session.active && recording?.hasWebcam == true,
            onPressed: () => _preview(RecordingPreviewMode.webcam),
          ),
          _PanelAction(
            icon: Icons.play_circle_outline,
            label: 'Replay this slide',
            enabled: !session.active && recording?.hasMedia == true,
            onPressed: () => _preview(RecordingPreviewMode.combined),
          ),
          _PanelAction(
            icon: Icons.delete_outline,
            label: 'Delete this recording',
            enabled:
                !session.active &&
                (recording != null || slide?.rehearsedDurationMs != null),
            destructive: true,
            onPressed: _deleteCurrentRecording,
          ),
          const SizedBox(height: 8),
          _PanelAction(
            icon: Icons.layers_clear_outlined,
            label: 'Clear all recordings',
            enabled:
                !session.active &&
                presentation.slides.any(
                  (item) =>
                      item.recording != null ||
                      item.rehearsedDurationMs != null,
                ),
            destructive: true,
            onPressed: _clearAllRecordings,
          ),
          const SizedBox(height: 16),
          _sectionHeader('Storage'),
          const SizedBox(height: 8),
          const Text(
            'Narration, camera clips and timings are embedded in the .pptx '
            'file. Save the presentation to keep them.',
            style: TextStyle(
              color: _kMuted,
              fontFamily: 'Segoe UI',
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );

    if (mobile) {
      return Container(
        color: const Color(0xFF171717),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 50,
              padding: const EdgeInsets.only(left: 16, right: 4),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: _kBorder)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.tune, color: _kAccent, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Recording tools',
                      style: TextStyle(
                        color: _kText,
                        fontFamily: 'Segoe UI',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 18),
                    color: Colors.white70,
                    tooltip: 'Close tools',
                  ),
                ],
              ),
            ),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Container(
      width: 310,
      decoration: const BoxDecoration(
        color: Color(0xFF171717),
        border: Border(left: BorderSide(color: _kBorder)),
      ),
      child: content,
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: _kMuted,
        fontFamily: 'Segoe UI',
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.0,
      ),
    );
  }

  // ── Transport ──────────────────────────────────────────────────────────────

  Widget _buildTransport(
    Presentation presentation,
    RecordingSessionState session,
    Slide? slide,
    int index,
  ) {
    final hasRecording = slide?.hasRecording == true;
    final hasSlides = presentation.slides.isNotEmpty;
    return Container(
      height: 88,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Color(0xFF141414),
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          _TransportIconButton(
            icon: Icons.skip_previous,
            tooltip: 'Previous slide',
            onPressed: index > 0
                ? () => ref
                      .read(recordingSessionProvider.notifier)
                      .previousSlide()
                : null,
          ),
          const SizedBox(width: 10),
          if (session.active)
            _PrimaryTransportButton(
              icon: session.paused ? Icons.play_arrow : Icons.pause,
              label: session.paused ? 'Resume' : 'Pause',
              onPressed: session.paused ? _resumeRecording : _pauseRecording,
            )
          else
            _PrimaryTransportButton(
              icon: Icons.fiber_manual_record,
              label: hasRecording ? 'Re-record slide' : 'Start recording',
              onPressed: hasSlides && !session.busy
                  ? () => _startRecording()
                  : null,
              filled: true,
            ),
          const SizedBox(width: 10),
          _TransportIconButton(
            icon: Icons.skip_next,
            tooltip: 'Next slide',
            onPressed: index < presentation.slides.length - 1
                ? () => ref.read(recordingSessionProvider.notifier).nextSlide()
                : null,
          ),
          const SizedBox(width: 22),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDuration(session.slideElapsedMs),
                style: const TextStyle(
                  color: _kText,
                  fontFamily: 'Segoe UI',
                  fontSize: 24,
                  fontWeight: FontWeight.w300,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Current slide · ${_formatDuration(session.sessionElapsedMs)} total',
                style: const TextStyle(
                  color: _kMuted,
                  fontFamily: 'Segoe UI',
                  fontSize: 10,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          if (session.active) _StopTransportButton(onPressed: _stopRecording),
          const Spacer(),
          if (!session.active &&
              presentation.slides.any(
                (item) =>
                    item.recording != null || item.rehearsedDurationMs != null,
              ))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF23301F),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF3C5A34)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: _kGreen, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Recording saved',
                    style: TextStyle(
                      color: Color(0xFFB6E3A8),
                      fontFamily: 'Segoe UI',
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(width: 12),
          if (!session.active && hasSlides)
            OutlinedButton.icon(
              onPressed: session.busy
                  ? null
                  : () => _startRecording(fromBeginning: true),
              icon: const Icon(Icons.replay, size: 16),
              label: const Text('From beginning'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white70,
                side: const BorderSide(color: Colors.white24),
                textStyle: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openToolsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF171717),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Consumer(
        builder: (sheetContext, sheetRef, _) {
          final presentation = sheetRef.watch(presentationControllerProvider);
          final session = sheetRef.watch(recordingSessionProvider);
          final slides = presentation.slides;
          final index = slides.isEmpty
              ? 0
              : session.slideIndex.clamp(0, slides.length - 1);
          final slide = slides.isEmpty ? null : slides[index];
          return SizedBox(
            height: mobileSheetHeight(sheetContext, fraction: 0.85),
            child: _buildToolsPanel(
              presentation,
              session,
              slide,
              index,
              mobile: true,
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileTransport(
    Presentation presentation,
    RecordingSessionState session,
    Slide? slide,
    int index, {
    bool compact = false,
  }) {
    final hasRecording = slide?.hasRecording == true;
    final hasSlides = presentation.slides.isNotEmpty;
    return Container(
      padding: compact
          ? const EdgeInsets.fromLTRB(6, 4, 6, 6)
          : const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF141414),
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                _formatDuration(session.slideElapsedMs),
                style: TextStyle(
                  color: _kText,
                  fontFamily: 'Segoe UI',
                  fontSize: compact ? 18 : 22,
                  fontWeight: FontWeight.w300,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_formatDuration(session.sessionElapsedMs)} total',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _kMuted,
                    fontFamily: 'Segoe UI',
                    fontSize: compact ? 9 : 10,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (!session.active && hasSlides)
                TextButton.icon(
                  onPressed: session.busy
                      ? null
                      : () => _startRecording(fromBeginning: true),
                  icon: Icon(Icons.replay, size: compact ? 13 : 14),
                  label: const Text('From start'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    textStyle: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: compact ? 10 : 11,
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 12),
                    minimumSize: Size(0, compact ? 32 : 40),
                  ),
                ),
            ],
          ),
          SizedBox(height: compact ? 2 : 4),
          Row(
            children: [
              _TransportIconButton(
                icon: Icons.skip_previous,
                tooltip: 'Previous slide',
                dense: compact,
                onPressed: index > 0
                    ? () => ref
                          .read(recordingSessionProvider.notifier)
                          .previousSlide()
                    : null,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: session.active
                    ? _PrimaryTransportButton(
                        icon: session.paused ? Icons.play_arrow : Icons.pause,
                        label: session.paused ? 'Resume' : 'Pause',
                        dense: compact,
                        onPressed: session.paused
                            ? _resumeRecording
                            : _pauseRecording,
                      )
                    : _PrimaryTransportButton(
                        icon: Icons.fiber_manual_record,
                        label: hasRecording
                            ? 'Re-record slide'
                            : 'Start recording',
                        dense: compact,
                        onPressed: hasSlides && !session.busy
                            ? () => _startRecording()
                            : null,
                        filled: true,
                      ),
              ),
              const SizedBox(width: 4),
              _TransportIconButton(
                icon: Icons.skip_next,
                tooltip: 'Next slide',
                dense: compact,
                onPressed: index < presentation.slides.length - 1
                    ? () => ref
                          .read(recordingSessionProvider.notifier)
                          .nextSlide()
                    : null,
              ),
              if (session.active) ...[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: _stopRecording,
                  icon: const Icon(Icons.stop, size: 22),
                  color: const Color(0xFFFF8A7A),
                  tooltip: 'Stop recording',
                  visualDensity: compact ? VisualDensity.compact : null,
                  constraints: compact
                      ? const BoxConstraints.tightFor(width: 40, height: 40)
                      : null,
                ),
              ],
              const SizedBox(width: 4),
              IconButton(
                onPressed: _openToolsSheet,
                icon: Icon(Icons.tune, size: compact ? 19 : 21),
                color: Colors.white70,
                tooltip: 'Recording tools',
                visualDensity: compact ? VisualDensity.compact : null,
                constraints: compact
                    ? const BoxConstraints.tightFor(width: 40, height: 40)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(int milliseconds) {
    if (milliseconds <= 0) return '0:00';
    final totalSeconds = milliseconds ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

// ── Small components ─────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final RecordingSessionState session;

  const _StatusPill({required this.session});

  @override
  Widget build(BuildContext context) {
    final (color, label) = session.active
        ? session.paused
              ? (const Color(0xFFE0A63A), 'Paused')
              : (_kAccent, 'Recording')
        : session.sessionElapsedMs > 0
        ? (const Color(0xFF6E6E6E), 'Review')
        : (const Color(0xFF6E6E6E), 'Ready');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (session.active && !session.paused)
            const _RecordingDot(size: 7)
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontFamily: 'Segoe UI',
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StageStatus extends StatelessWidget {
  final RecordingSessionState session;

  const _StageStatus({required this.session});

  @override
  Widget build(BuildContext context) {
    final active = session.active;
    final paused = session.paused;
    final color = active
        ? paused
              ? const Color(0xFFE0A63A)
              : _kAccent
        : const Color(0xFF6E6E6E);
    final label = active
        ? paused
              ? 'PAUSED'
              : 'RECORDING'
        : session.sessionElapsedMs > 0
        ? 'RECORDED'
        : 'READY';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (active && !paused)
            const _RecordingDot(size: 7)
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontFamily: 'Segoe UI',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordingDot extends StatelessWidget {
  final double size;

  const _RecordingDot({this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFFF4B3E),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x88FF4B3E), blurRadius: 6, spreadRadius: 1),
        ],
      ),
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  final IconData icon;
  final String label;

  const _CameraPlaceholder({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28, color: Colors.white24),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white38,
              fontFamily: 'Segoe UI',
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _CounterPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool active;

  const _CounterPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF2A2A2A) : const Color(0xFF232323),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: active ? _kGreen : Colors.white30),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: _kMuted,
              fontFamily: 'Segoe UI',
              fontSize: 9,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              color: active ? Colors.white : Colors.white38,
              fontFamily: 'Segoe UI',
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool switchValue;
  final bool switchEnabled;
  final ValueChanged<bool> onChanged;
  final Widget? trailing;

  const _DeviceCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.switchValue,
    required this.switchEnabled,
    required this.onChanged,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
      decoration: BoxDecoration(
        color: _kPanel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _kText,
                    fontFamily: 'Segoe UI',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kMuted,
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
          Transform.scale(
            scale: 0.78,
            child: Switch(
              value: switchValue,
              onChanged: switchEnabled ? onChanged : null,
              activeThumbColor: Colors.white,
              activeTrackColor: _kAccent,
              inactiveThumbColor: Colors.white54,
              inactiveTrackColor: const Color(0xFF3A3A3A),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceDropdown extends StatelessWidget {
  final IconData icon;
  final String? value;
  final String hint;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?>? onChanged;

  const _DeviceDropdown({
    required this.icon,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && items.any((item) => item.value == value);
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: _kPanelRaised,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: _kMuted),
          const SizedBox(width: 4),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: hasValue ? value : null,
                hint: Text(
                  hint,
                  style: const TextStyle(
                    color: _kMuted,
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                  ),
                ),
                items: items,
                onChanged: onChanged,
                isExpanded: true,
                dropdownColor: _kPanelRaised,
                iconEnabledColor: _kMuted,
                iconSize: 16,
                style: const TextStyle(
                  color: Colors.white70,
                  fontFamily: 'Segoe UI',
                  fontSize: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioMeter extends StatelessWidget {
  final double value;
  final double db;
  final bool live;

  const _AudioMeter({
    required this.value,
    required this.db,
    required this.live,
  });

  @override
  Widget build(BuildContext context) {
    final level = value.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 12,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0xFF323232)),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 90),
                        curve: Curves.easeOut,
                        width: constraints.maxWidth * level,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF4CAF50),
                              Color(0xFFA5D64B),
                              Color(0xFFFFC107),
                              Color(0xFFFF5722),
                            ],
                          ),
                        ),
                      ),
                    ),
                    for (var i = 1; i < 12; i++)
                      Align(
                        alignment: Alignment((i / 6.0) - 1.0, 0),
                        child: Container(
                          width: 1,
                          height: 12,
                          color: Colors.black26,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Text(
              live ? 'Live input' : 'Muted',
              style: TextStyle(
                color: live ? _kGreen : _kMuted,
                fontFamily: 'Segoe UI',
                fontSize: 9,
              ),
            ),
            const Spacer(),
            Text(
              live ? '${db.toStringAsFixed(0)} dBFS' : '—',
              style: const TextStyle(
                color: _kMuted,
                fontFamily: 'Segoe UI',
                fontSize: 9,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecordingSummary extends StatelessWidget {
  final SlideRecording? recording;
  final int index;

  const _RecordingSummary({required this.recording, required this.index});

  @override
  Widget build(BuildContext context) {
    if (recording == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _kPanel,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: _kBorder),
        ),
        child: const Text(
          'This slide has no narration or camera recording yet.',
          style: TextStyle(
            color: _kMuted,
            fontFamily: 'Segoe UI',
            fontSize: 10,
            height: 1.35,
          ),
        ),
      );
    }
    final audioMs = recording!.audioClips.fold<int>(
      0,
      (sum, clip) => sum + clip.durationMs,
    );
    final videoMs = recording!.webcamClips.fold<int>(
      0,
      (sum, clip) => sum + clip.durationMs,
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kPanel,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Slide ${index + 1} · ${_formatMs(recording!.durationMs)}',
            style: const TextStyle(
              color: _kText,
              fontFamily: 'Segoe UI',
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${recording!.audioClips.length} narration clip(s) · '
            '${_formatMs(audioMs)}',
            style: const TextStyle(
              color: _kMuted,
              fontFamily: 'Segoe UI',
              fontSize: 9,
            ),
          ),
          Text(
            '${recording!.webcamClips.length} camera clip(s) · '
            '${_formatMs(videoMs)}',
            style: const TextStyle(
              color: _kMuted,
              fontFamily: 'Segoe UI',
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  String _formatMs(int ms) {
    final seconds = ms ~/ 1000;
    return '$seconds s';
  }
}

class _PanelAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool destructive;
  final VoidCallback onPressed;

  const _PanelAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? Colors.white24
        : destructive
        ? const Color(0xFFE88A7C)
        : Colors.white70;
    return SizedBox(
      height: 32,
      child: TextButton(
        onPressed: enabled ? onPressed : null,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          foregroundColor: color,
          disabledForegroundColor: Colors.white24,
          alignment: Alignment.centerLeft,
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontFamily: 'Segoe UI',
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransportIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool dense;

  const _TransportIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: dense ? 20 : 22),
      color: Colors.white70,
      disabledColor: Colors.white24,
      tooltip: tooltip,
      visualDensity: dense ? VisualDensity.compact : null,
      constraints: dense
          ? const BoxConstraints.tightFor(width: 40, height: 40)
          : null,
    );
  }
}

class _PrimaryTransportButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool dense;

  const _PrimaryTransportButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontFamily: 'Segoe UI',
      fontSize: dense ? 11 : 12,
      fontWeight: filled ? FontWeight.w600 : FontWeight.w400,
    );
    return SizedBox(
      height: dense ? 40 : 46,
      child: filled
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: dense ? 18 : 20),
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              style: FilledButton.styleFrom(
                backgroundColor: _kAccent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFF3A3A3A),
                disabledForegroundColor: Colors.white38,
                padding: EdgeInsets.symmetric(horizontal: dense ? 10 : 18),
                textStyle: textStyle,
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: dense ? 18 : 20),
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white30),
                padding: EdgeInsets.symmetric(horizontal: dense ? 10 : 16),
                textStyle: textStyle,
              ),
            ),
    );
  }
}

class _StopTransportButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _StopTransportButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.stop, size: 20),
        label: const Text('Stop'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFFF8A7A),
          side: const BorderSide(color: Color(0xFF8A3A2F)),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
