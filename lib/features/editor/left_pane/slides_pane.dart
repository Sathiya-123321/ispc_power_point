import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';

class LeftPane extends ConsumerWidget {
  const LeftPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presentation = ref.watch(presentationControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    return Container(
      width: 256,
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(right: BorderSide(color: AppColors.border, width: 1.0)),
      ),
      child: Column(
        children: [
          // Left Pane Tabs: Slides & Outline
          Container(
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                _buildPaneTab(
                  'Slides',
                  editorState.activeLeftTab == 'Slides',
                  () {
                    editorNotifier.setLeftTab('Slides');
                  },
                ),
                _buildPaneTab(
                  'Outline',
                  editorState.activeLeftTab == 'Outline',
                  () {
                    editorNotifier.setLeftTab('Outline');
                  },
                ),
              ],
            ),
          ),

          // Content based on active tab
          Expanded(
            child: editorState.activeLeftTab == 'Slides'
                ? ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 10.0,
                    ),
                    itemCount: presentation.slides.length,
                    onReorderItem: (oldIndex, newIndex) {
                      presNotifier.reorderSlide(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final slide = presentation.slides[index];
                      final isSelected = editorState.currentSlideIndex == index;

                      return _SlideThumbnailCard(
                        key: ValueKey(slide.id),
                        slide: slide,
                        displayIndex: index + 1,
                        isSelected: isSelected,
                        onTap: () => editorNotifier.selectSlide(index),
                        onDuplicate: () => presNotifier.duplicateSlide(index),
                        onDelete: () => presNotifier.deleteSlide(index),
                        onNewSlide: () =>
                            presNotifier.addSlide(insertAfterIndex: index),
                        onResetSlide: () => presNotifier.resetSlide(index),
                        onChangeLayout: (l) =>
                            presNotifier.changeSlideLayout(index, l),
                        onToggleHidden: () =>
                            presNotifier.toggleSlideHidden(index),
                      );
                    },
                  )
                : _buildOutlineView(
                    presentation.slides,
                    editorState.currentSlideIndex,
                    editorNotifier,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaneTab(String label, bool isActive, VoidCallback onTap) {
    return Expanded(
      child: _PaneTab(label: label, isActive: isActive, onTap: onTap),
    );
  }

  Widget _buildOutlineView(
    List<Slide> slides,
    int currentIdx,
    EditorController notifier,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: slides.length,
      itemBuilder: (context, index) {
        final slide = slides[index];
        final title =
            slide.elements.isNotEmpty && slide.elements.first.text.isNotEmpty
            ? slide.elements.first.text
            : 'Slide ${index + 1}';

        return ListTile(
          dense: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          selected: currentIdx == index,
          selectedTileColor: AppColors.accentTint,
          leading: Text(
            '${index + 1}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          ),
          title: Text(
            title,
            style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
          ),
          onTap: () => notifier.selectSlide(index),
        );
      },
    );
  }
}

class _PaneTab extends StatefulWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _PaneTab({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_PaneTab> createState() => _PaneTabState();
}

class _PaneTabState extends State<_PaneTab> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            color: _isHovered && !widget.isActive
                ? AppColors.surfaceAlt
                : Colors.transparent,
            border: widget.isActive
                ? const Border(
                    bottom: BorderSide(color: AppColors.accent, width: 2),
                  )
                : const Border(
                    bottom: BorderSide(color: Colors.transparent, width: 2),
                  ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 12,
              fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w400,
              color: widget.isActive ? AppColors.text : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideThumbnailCard extends StatelessWidget {
  final Slide slide;
  final int displayIndex;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onNewSlide;
  final VoidCallback onResetSlide;
  final ValueChanged<SlideLayoutType> onChangeLayout;
  final VoidCallback onToggleHidden;

  const _SlideThumbnailCard({
    super.key,
    required this.slide,
    required this.displayIndex,
    required this.isSelected,
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
    required this.onNewSlide,
    required this.onResetSlide,
    required this.onChangeLayout,
    required this.onToggleHidden,
  });

  void _showThumbnailContextMenu(BuildContext context, Offset globalPos) {
    final messenger = ScaffoldMessenger.of(context);
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPos.dx,
        globalPos.dy,
        globalPos.dx + 1,
        globalPos.dy + 1,
      ),
      items: [
        const PopupMenuItem(value: 'new', child: Text('New Slide')),
        const PopupMenuItem(value: 'duplicate', child: Text('Duplicate Slide')),
        const PopupMenuItem(value: 'delete', child: Text('Delete Slide')),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'hide',
          child: Text(slide.isHidden ? 'Unhide Slide' : 'Hide Slide'),
        ),
        const PopupMenuItem(value: 'layout', child: Text('Layout...')),
        const PopupMenuItem(value: 'reset', child: Text('Reset Slide')),
      ],
    ).then((val) {
      if (val == null) return;
      if (val == 'new') {
        onNewSlide();
      } else if (val == 'duplicate') {
        onDuplicate();
      } else if (val == 'delete') {
        onDelete();
      } else if (val == 'reset') {
        onResetSlide();
      } else if (val == 'hide') {
        onToggleHidden();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              slide.isHidden
                  ? 'Slide $displayIndex unhidden.'
                  : 'Slide $displayIndex hidden from show.',
            ),
            duration: const Duration(milliseconds: 1000),
          ),
        );
      } else if (val == 'layout') {
        onChangeLayout(SlideLayoutType.titleAndContent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Slide number
          SizedBox(
            width: 20,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '$displayIndex',
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: slide.isHidden
                      ? AppColors.disabled
                      : (isSelected ? AppColors.text : AppColors.textTertiary),
                  decoration: slide.isHidden
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Real Miniature Preview Box
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              onSecondaryTapUp: (details) =>
                  _showThumbnailContextMenu(context, details.globalPosition),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(3.0),
                    border: Border.all(
                      color: isSelected ? AppColors.accent : AppColors.border,
                      width: isSelected ? 2.0 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? const []
                        : const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(1.5),
                    child: Stack(
                      children: [
                        // Miniature content
                        FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 800,
                            height: 600,
                            child: Stack(
                              children: slide.elements.map((el) {
                                final bool isTitle =
                                    el.isPlaceholder &&
                                    el.placeholderHint.toLowerCase().contains(
                                      'title',
                                    ) &&
                                    !el.placeholderHint.toLowerCase().contains(
                                      'sub',
                                    );
                                return Positioned(
                                  left: el.x,
                                  top: el.y,
                                  width: el.width,
                                  height: el.height,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    alignment: isTitle
                                        ? Alignment.center
                                        : Alignment.topLeft,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.black12),
                                      color: el.type == SlideElementType.shape
                                          ? const Color(0xFF4472C4)
                                                .withValues(alpha: 0.15)
                                          : Colors.transparent,
                                    ),
                                    child: Text(
                                      el.text.isNotEmpty
                                          ? el.text
                                          : el.placeholderHint,
                                      textAlign: el.alignment,
                                      softWrap: true,
                                      style: TextStyle(
                                        fontFamily: el.fontFamily,
                                        fontSize: el.fontSize,
                                        fontWeight: el.isBold
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontStyle: el.isItalic
                                            ? FontStyle.italic
                                            : FontStyle.normal,
                                        decoration: TextDecoration.combine([
                                          if (el.isUnderline)
                                            TextDecoration.underline,
                                          if (el.isStrikethrough)
                                            TextDecoration.lineThrough,
                                        ]),
                                        letterSpacing: el.letterSpacing,
                                        height: el.lineSpacing,
                                        color: el.text.isNotEmpty
                                            ? el.fontColor
                                            : const Color(0xFF888888),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                        if (slide.isHidden)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xCC555555),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.visibility_off,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'HIDDEN',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
