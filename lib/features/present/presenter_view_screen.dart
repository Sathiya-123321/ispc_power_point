import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/presentation_controller.dart';
import '../../state/present_controller.dart';
import '../editor/canvas/slide_preview.dart';

/// Presenter View: current slide, next slide, speaker notes and elapsed time.
///
/// The presenter window runs alongside the slideshow. It is intentionally a
/// read-only auxiliary view; navigation remains in the slideshow window.
class PresenterViewScreen extends ConsumerStatefulWidget {
  const PresenterViewScreen({super.key});

  @override
  ConsumerState<PresenterViewScreen> createState() =>
      _PresenterViewScreenState();
}

class _PresenterViewScreenState extends ConsumerState<PresenterViewScreen> {
  Timer? _timer;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _format(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final present = ref.watch(presentControllerProvider);
    final slides = presentation.slides;
    final index = slides.isEmpty
        ? 0
        : present.currentSlideIndex.clamp(0, slides.length - 1);
    final current = slides.isEmpty ? null : slides[index];
    final next = index + 1 < slides.length ? slides[index + 1] : null;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Presenter View',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 24),
                  _chip('Elapsed ${_format(_elapsedSeconds)}'),
                  const SizedBox(width: 12),
                  _chip(
                    slides.isEmpty
                        ? 'Slide 0 of 0'
                        : 'Slide ${index + 1} of ${slides.length}',
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => context.go('/editor'),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Close'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          Expanded(
                            child: _slideFrame(
                              'Current Slide',
                              current,
                              presentation,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 170,
                            child: _slideFrame(
                              'Next Slide',
                              next,
                              presentation,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Speaker Notes',
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Segoe UI',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Text(
                                  current == null
                                      ? 'No slide selected.'
                                      : (current.notes.trim().isEmpty
                                            ? 'No speaker notes for this slide.'
                                            : current.notes),
                                  style: TextStyle(
                                    color:
                                        current == null ||
                                            current.notes.trim().isEmpty
                                        ? Colors.white38
                                        : Colors.white,
                                    fontFamily: 'Segoe UI',
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            const Divider(color: Colors.white24),
                            const Text(
                              'Controls',
                              style: TextStyle(
                                color: Colors.white70,
                                fontFamily: 'Segoe UI',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Use the slideshow window for navigation.\n'
                              'Esc ends the show; B/W toggle black/white screen.',
                              style: TextStyle(
                                color: Colors.white54,
                                fontFamily: 'Segoe UI',
                                fontSize: 11,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF333333),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontFamily: 'Segoe UI',
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _slideFrame(String title, dynamic slide, dynamic presentation) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF3A3A3A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontFamily: 'Segoe UI',
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: slide == null
                ? const Center(
                    child: Text(
                      'No slide',
                      style: TextStyle(color: Colors.white38),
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
        ],
      ),
    );
  }
}
