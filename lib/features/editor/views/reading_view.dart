import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import 'slide_preview.dart';

/// Full-window, read-only reading view shown by View > Reading View.
class ReadingView extends ConsumerWidget {
  const ReadingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    final index = presentation.slides.isEmpty
        ? 0
        : editorState.currentSlideIndex.clamp(
            0,
            presentation.slides.length - 1,
          );
    final Slide slide = presentation.slides[index];

    void previous() {
      if (index > 0) editorNotifier.selectSlide(index - 1);
    }

    void next() {
      if (index < presentation.slides.length - 1) {
        editorNotifier.selectSlide(index + 1);
      }
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): previous,
        const SingleActivator(LogicalKeyboardKey.arrowRight): next,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            editorNotifier.setViewMode(EditorViewMode.normal),
      },
      child: Focus(
        autofocus: true,
        child: Container(
          color: AppColors.workspace,
          child: Column(
            children: [
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.chrome_reader_mode_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Reading View',
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Slide ${index + 1} of ${presentation.slides.length}',
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () =>
                          editorNotifier.setViewMode(EditorViewMode.normal),
                      icon: const Icon(Icons.close, size: 14),
                      label: const Text(
                        'End Reading View',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 24),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SlidePreview(
                            presentation: presentation,
                            slide: slide,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _NavButton(
                          icon: Icons.navigate_before,
                          tooltip: 'Previous slide',
                          onPressed: index > 0 ? previous : null,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 20,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _NavButton(
                          icon: Icons.navigate_next,
                          tooltip: 'Next slide',
                          onPressed: index < presentation.slides.length - 1
                              ? next
                              : null,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 12,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < presentation.slides.length; i++)
                              GestureDetector(
                                onTap: () => editorNotifier.selectSlide(i),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i == index
                                        ? AppColors.accent
                                        : AppColors.borderStrong,
                                  ),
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
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _NavButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        elevation: 2,
        shadowColor: const Color(0x33000000),
        shape: CircleBorder(
          side: BorderSide(
            color: onPressed == null
                ? AppColors.border
                : AppColors.borderStrong,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              icon,
              size: 30,
              color: onPressed == null
                  ? AppColors.disabled
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
