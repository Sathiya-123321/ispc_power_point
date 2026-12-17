import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/presentation_controller.dart';
import '../editor/canvas/slide_preview.dart';

/// Rehearse Timings / Record Slide Show timing capture.
///
/// Times how long each slide is visible and writes the result to
/// [Slide.rehearsedDurationMs] so Slide Show can use those timings. Narration
/// capture is not available in this build; the screen reports that honestly.
class RehearseScreen extends ConsumerStatefulWidget {
  final int initialSlideIndex;
  final bool recordMode;

  const RehearseScreen({
    super.key,
    this.initialSlideIndex = 0,
    this.recordMode = false,
  });

  @override
  ConsumerState<RehearseScreen> createState() => _RehearseScreenState();
}

class _RehearseScreenState extends ConsumerState<RehearseScreen> {
  final FocusNode _focusNode = FocusNode();
  Timer? _ticker;
  late int _index;
  final Map<int, int> _elapsedMs = {};
  final Map<int, int> _slideStartedAt = {};
  int _sessionElapsedSeconds = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    final slides = ref.read(presentationControllerProvider).slides;
    _index = slides.isEmpty
        ? 0
        : widget.initialSlideIndex.clamp(0, slides.length - 1);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _sessionElapsedSeconds++);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _beginSlide(_index);
    });
  }

  @override
  void dispose() {
    _commitCurrentSlide();
    _ticker?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _beginSlide(int index) {
    _slideStartedAt[index] = DateTime.now().millisecondsSinceEpoch;
  }

  void _commitCurrentSlide() {
    final started = _slideStartedAt[_index];
    if (started == null) return;
    final elapsed = DateTime.now().millisecondsSinceEpoch - started;
    _elapsedMs[_index] = (_elapsedMs[_index] ?? 0) + elapsed;
    _slideStartedAt.remove(_index);
  }

  void _goTo(int index) {
    final slides = ref.read(presentationControllerProvider).slides;
    if (index < 0 || index >= slides.length) return;
    setState(() {
      _commitCurrentSlide();
      _index = index;
      _beginSlide(index);
    });
  }

  void _finish() {
    if (_finishing) return;
    _finishing = true;
    _commitCurrentSlide();
    final slides = ref.read(presentationControllerProvider);
    final notifier = ref.read(presentationControllerProvider.notifier);
    _elapsedMs.forEach((index, ms) {
      if (index >= 0 && index < slides.slides.length && ms > 0) {
        notifier.setSlideRehearsedDuration(index, ms);
      }
    });
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Rehearsal timings saved for ${_elapsedMs.length} '
          '${_elapsedMs.length == 1 ? 'slide' : 'slides'}.',
        ),
      ),
    );
    context.go('/editor');
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final key = event.logicalKey;
    final slides = ref.read(presentationControllerProvider).slides;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter) {
      if (_index < slides.length - 1) {
        _goTo(_index + 1);
      } else {
        _finish();
      }
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      if (_index > 0) _goTo(_index - 1);
    } else if (key == LogicalKeyboardKey.escape) {
      _finish();
    }
  }

  String _format(int ms) {
    final totalSeconds = (ms / 1000).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final slides = presentation.slides;
    final slide = slides.isEmpty ? null : slides[_index];
    final currentMs = _currentSlideElapsed();

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          children: [
            Container(
              height: 52,
              color: const Color(0xFF1F1F1F),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.recordMode
                        ? 'Record Slide Show'
                        : 'Rehearse Timings',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 24),
                  Text(
                    'Slide ${_index + 1} of ${slides.length}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 24),
                  Text(
                    'Current: ${_format(currentMs)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Session: ${_format(_sessionElapsedSeconds * 1000)}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 16),
                  OutlinedButton.icon(
                    onPressed: _finish,
                    icon: const Icon(Icons.stop, size: 16),
                    label: const Text('End Rehearsal'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.recordMode)
              Container(
                width: double.infinity,
                color: const Color(0xFF3D2B00),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: const Text(
                  'Timing recording is active. Narration audio recording is not supported in this build.',
                  style: TextStyle(
                    color: Color(0xFFFFD77A),
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                  ),
                ),
              ),
            Expanded(
              child: slide == null
                  ? const Center(
                      child: Text(
                        'There are no slides to rehearse.',
                        style: TextStyle(color: Colors.white),
                      ),
                    )
                  : Center(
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
            Container(
              color: const Color(0xFF1F1F1F),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                    icon: const Icon(Icons.skip_previous),
                    color: Colors.white,
                    disabledColor: Colors.white24,
                    tooltip: 'Previous slide',
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _format(currentMs),
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 28,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: _index < slides.length - 1
                        ? () => _goTo(_index + 1)
                        : _finish,
                    icon: const Icon(Icons.skip_next),
                    color: Colors.white,
                    tooltip: _index < slides.length - 1
                        ? 'Next slide'
                        : 'Finish rehearsal',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _currentSlideElapsed() {
    final started = _slideStartedAt[_index];
    final base = _elapsedMs[_index] ?? 0;
    if (started == null) return base;
    return base + DateTime.now().millisecondsSinceEpoch - started;
  }
}
