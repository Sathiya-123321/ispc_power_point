import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/presentation.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import 'canvas/slide_preview.dart';

/// PowerPoint-style vertical slide navigation rail for the touch editor.
/// On phones it is a compact 112 px rail that can collapse to a 44 px handle;
/// tablets get a wider rail with roomier thumbnails.
class MobileSlidePanel extends ConsumerWidget {
  final bool expanded;
  final double expandedWidth;
  final VoidCallback onToggle;
  final VoidCallback onOpenGrid;
  final ValueChanged<int> onSlideMenu;

  const MobileSlidePanel({
    super.key,
    required this.expanded,
    required this.expandedWidth,
    required this.onToggle,
    required this.onOpenGrid,
    required this.onSlideMenu,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final currentIndex = editorState.currentSlideIndex.clamp(
      0,
      presentation.slides.isEmpty ? 0 : presentation.slides.length - 1,
    );

    if (!expanded) {
      return Container(
        width: 44,
        decoration: const BoxDecoration(
          color: AppColors.surfaceMuted,
          border: Border(right: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          children: [
            IconButton(
              tooltip: 'Show slide thumbnails',
              visualDensity: VisualDensity.compact,
              onPressed: onToggle,
              icon: const Icon(Icons.chevron_right, size: 20),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Center(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    'Slides',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            Text(
              '${currentIndex + 1}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            IconButton(
              tooltip: 'All slides',
              visualDensity: VisualDensity.compact,
              onPressed: onOpenGrid,
              icon: const Icon(Icons.grid_view_rounded, size: 18),
            ),
            const SizedBox(height: 4),
          ],
        ),
      );
    }

    return Container(
      width: expandedWidth,
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 34,
            padding: const EdgeInsets.only(left: 8, right: 2),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Slides',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Collapse slide thumbnails',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 30,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: onToggle,
                  icon: const Icon(Icons.chevron_left, size: 19),
                ),
              ],
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: presentation.slides.length,
              onReorderItem: (oldIndex, newIndex) {
                presNotifier.reorderSlide(
                  oldIndex,
                  newIndex > oldIndex ? newIndex + 1 : newIndex,
                );
                editorNotifier.selectSlide(newIndex);
              },
              proxyDecorator: (child, index, animation) {
                return Material(
                  color: Colors.transparent,
                  elevation: 4,
                  child: child,
                );
              },
              itemBuilder: (context, index) {
                final slide = presentation.slides[index];
                final selected = index == currentIndex;
                return _RailThumbnail(
                  key: ValueKey('mobile-slide-${slide.id}'),
                  index: index,
                  selected: selected,
                  hidden: slide.isHidden,
                  presentation: presentation,
                  onTap: () => editorNotifier.selectSlide(index),
                  onLongPress: () => onSlideMenu(index),
                );
              },
            ),
          ),
          Container(
            height: 46,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'New slide',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    presNotifier.addSlide(insertAfterIndex: currentIndex);
                    editorNotifier.selectSlide(currentIndex + 1);
                  },
                  icon: const Icon(Icons.add, size: 20),
                ),
                IconButton(
                  tooltip: 'All slides',
                  visualDensity: VisualDensity.compact,
                  onPressed: onOpenGrid,
                  icon: const Icon(Icons.grid_view_rounded, size: 19),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailThumbnail extends StatelessWidget {
  final int index;
  final bool selected;
  final bool hidden;
  final Presentation presentation;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _RailThumbnail({
    super.key,
    required this.index,
    required this.selected,
    required this.hidden,
    required this.presentation,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final slide = presentation.slides[index];
    final thumbnail = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.borderStrong,
              width: selected ? 2.2 : 1,
            ),
            borderRadius: BorderRadius.circular(3),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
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
              if (hidden)
                const Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.visibility_off,
                    size: 12,
                    color: Color(0xCC444444),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 2, 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 17,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: hidden
                      ? AppColors.disabled
                      : (selected ? AppColors.accent : AppColors.textTertiary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(child: thumbnail),
          ReorderableDragStartListener(
            index: index,
            child: const SizedBox(
              width: 24,
              height: 44,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(
                    Icons.drag_indicator,
                    size: 18,
                    color: AppColors.textTertiary,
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
