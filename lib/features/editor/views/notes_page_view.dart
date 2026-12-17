import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import 'slide_preview.dart';

/// Editable notes page shown by View > Notes Page.
class NotesPageView extends ConsumerStatefulWidget {
  const NotesPageView({super.key});

  @override
  ConsumerState<NotesPageView> createState() => _NotesPageViewState();
}

class _NotesPageViewState extends ConsumerState<NotesPageView> {
  final TextEditingController _notesController = TextEditingController();
  String? _loadedSlideId;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    final index = presentation.slides.isEmpty
        ? 0
        : editorState.currentSlideIndex.clamp(
            0,
            presentation.slides.length - 1,
          );
    final slide = presentation.slides[index];

    if (_loadedSlideId != slide.id) {
      _loadedSlideId = slide.id;
      _notesController.text = slide.notes;
    }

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
                  Icons.note_outlined,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Notes Page',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Previous slide',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  onPressed: index > 0
                      ? () => editorNotifier.selectSlide(index - 1)
                      : null,
                  icon: const Icon(Icons.navigate_before),
                ),
                Text(
                  'Slide ${index + 1} of ${presentation.slides.length}',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
                IconButton(
                  tooltip: 'Next slide',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  onPressed: index < presentation.slides.length - 1
                      ? () => editorNotifier.selectSlide(index + 1)
                      : null,
                  icon: const Icon(Icons.navigate_next),
                ),
                const SizedBox(width: 8),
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
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: AspectRatio(
                  aspectRatio: 0.72,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 14,
                          offset: Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SlidePreview(
                                presentation: presentation,
                                slide: slide,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 10),
                        const Text(
                          'Notes',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          flex: 4,
                          child: TextField(
                            controller: _notesController,
                            expands: true,
                            maxLines: null,
                            textAlignVertical: TextAlignVertical.top,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 13,
                              height: 1.35,
                              color: AppColors.text,
                            ),
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                              hintText: 'Type speaker notes for this slide...',
                              fillColor: AppColors.surfaceMuted,
                              filled: true,
                              contentPadding: EdgeInsets.all(10),
                            ),
                            onChanged: (value) =>
                                presNotifier.updateSlideNotes(index, value),
                          ),
                        ),
                      ],
                    ),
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
