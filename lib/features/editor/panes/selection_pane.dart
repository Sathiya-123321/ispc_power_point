import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';

class SelectionPane extends ConsumerWidget {
  const SelectionPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presentation = ref.watch(presentationControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    final slideIndex = editorState.currentSlideIndex;
    final currentSlide = slideIndex < presentation.slides.length
        ? presentation.slides[slideIndex]
        : null;
    final elements = currentSlide?.elements.reversed.toList() ?? [];

    final isMobile = useMobileLayout(context);
    return Container(
      width: isMobile ? double.infinity : 260,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: isMobile
            ? null
            : const Border(
                left: BorderSide(color: AppColors.border, width: 1.0),
              ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(
                bottom: BorderSide(color: AppColors.border, width: 1.0),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.layers_outlined,
                  size: 16,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Selection and Visibility',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => editorNotifier.toggleSelectionPane(false),
                  child: const Icon(
                    Icons.close,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Action bar (Show All, Hide All)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () {},
                  child: const Text('Show All', style: TextStyle(fontSize: 11)),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text('Hide All', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),

          // Shapes list
          Expanded(
            child: elements.isEmpty
                ? const Center(
                    child: Text(
                      'No objects on slide',
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: elements.length,
                    itemBuilder: (context, index) {
                      final el = elements[index];
                      final isSelected = editorState.selectedElementId == el.id;
                      String title = el.type.name;
                      if (el.text.isNotEmpty) {
                        title = el.text.length > 20
                            ? '${el.text.substring(0, 18)}...'
                            : el.text;
                      } else if (el.placeholderHint.isNotEmpty) {
                        title = el.placeholderHint;
                      }

                      return InkWell(
                        onTap: () => editorNotifier.selectElement(el.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          color: isSelected
                              ? AppColors.accentTint
                              : Colors.transparent,
                          child: Row(
                            children: [
                              Icon(
                                el.type.name == 'text'
                                    ? Icons.text_fields
                                    : Icons.crop_square,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.keyboard_arrow_up,
                                  size: 14,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: 'Bring Forward',
                                onPressed: () => presNotifier
                                    .bringElementToFront(slideIndex, el.id),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 14,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: 'Send Backward',
                                onPressed: () => presNotifier.sendElementToBack(
                                  slideIndex,
                                  el.id,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.visibility_outlined,
                                size: 14,
                                color: AppColors.textTertiary,
                              ),
                            ],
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
}
