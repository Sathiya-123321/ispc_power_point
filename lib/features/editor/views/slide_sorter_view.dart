import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import 'slide_preview.dart';

/// Lightweight slide sorter shown by View > Slide Sorter.
class SlideSorterView extends ConsumerWidget {
  const SlideSorterView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.workspaceGradientStart,
            AppColors.workspaceGradientEnd,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.grid_view,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Slide Sorter',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                Text(
                  '${presentation.slides.length} slides  ·  double-click a slide to edit',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = (constraints.maxWidth / 250).floor().clamp(
                  1,
                  6,
                );
                return GridView.builder(
                  padding: const EdgeInsets.all(18),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.42,
                  ),
                  itemCount: presentation.slides.length,
                  itemBuilder: (context, index) {
                    final slide = presentation.slides[index];
                    final selected = editorState.currentSlideIndex == index;
                    return GestureDetector(
                      onTap: () => editorNotifier.selectSlide(index),
                      onDoubleTap: () {
                        editorNotifier.selectSlide(index);
                        editorNotifier.setViewMode(EditorViewMode.normal);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.accent
                                    : AppColors.border,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Container(
                                color: Colors.white,
                                padding: const EdgeInsets.all(2),
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SlidePreview(
                                    presentation: presentation,
                                    slide: slide,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: slide.isHidden
                                      ? const Color(0xFF999999)
                                      : const Color(0xFF444444),
                                  decoration: slide.isHidden
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                              if (slide.isHidden) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.visibility_off,
                                  size: 12,
                                  color: Color(0xFF999999),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () => presNotifier.addSlide(
                    insertAfterIndex: editorState.currentSlideIndex,
                  ),
                  icon: const Icon(Icons.add, size: 14),
                  label: const Text(
                    'New Slide',
                    style: TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 22),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => presNotifier.duplicateSlide(
                    editorState.currentSlideIndex,
                  ),
                  icon: const Icon(Icons.copy, size: 14),
                  label: const Text(
                    'Duplicate',
                    style: TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 22),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.normal),
                  icon: const Icon(Icons.edit, size: 14),
                  label: const Text(
                    'Normal View',
                    style: TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 22),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
