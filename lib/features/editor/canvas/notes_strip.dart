import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';

class NotesStrip extends ConsumerStatefulWidget {
  const NotesStrip({super.key});

  @override
  ConsumerState<NotesStrip> createState() => _NotesStripState();
}

class _NotesStripState extends ConsumerState<NotesStrip> {
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    final currentSlideIndex = editorState.currentSlideIndex < presentation.slides.length
        ? editorState.currentSlideIndex
        : 0;
    final currentSlide = presentation.slides[currentSlideIndex];

    if (_notesController.text != currentSlide.notes) {
      _notesController.text = currentSlide.notes;
    }

    return Container(
      height: 38,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFC4CAD3), width: 1.0),
          bottom: BorderSide(color: Color(0xFFC4CAD3), width: 1.0),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
      child: Row(
        children: [
          const Icon(Icons.edit_note, size: 18, color: Color(0xFF666666)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _notesController,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 12,
                color: AppColors.text,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Click to add notes',
                hintStyle: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 12,
                  color: Color(0xFF888888),
                  fontStyle: FontStyle.italic,
                ),
              ),
              onChanged: (val) {
                presNotifier.updateSlideNotes(currentSlideIndex, val);
              },
            ),
          ),
        ],
      ),
    );
  }
}
