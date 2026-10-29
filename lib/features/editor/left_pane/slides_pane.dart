import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide.dart';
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
      width: 300,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE2EDF9),
            Color(0xFFBDD4EE),
          ],
        ),
        border: Border(
          right: BorderSide(color: Color(0xFFA9C4E4), width: 1.0),
        ),
      ),
      child: Column(
        children: [
          // Left Pane Tabs: Slides & Outline
          Container(
            height: 32,
            color: const Color(0xFFD3E3F4),
            child: Row(
              children: [
                _buildPaneTab('Slides', editorState.activeLeftTab == 'Slides', () {
                  editorNotifier.setLeftTab('Slides');
                }),
                _buildPaneTab('Outline', editorState.activeLeftTab == 'Outline', () {
                  editorNotifier.setLeftTab('Outline');
                }),
              ],
            ),
          ),

          // Slide List
          Expanded(
            child: editorState.activeLeftTab == 'Slides'
                ? ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    itemCount: presentation.slides.length,
                    onReorderItem: (oldIdx, newIdx) {
                      presNotifier.reorderSlide(oldIdx, newIdx);
                    },
                    itemBuilder: (context, index) {
                      final slide = presentation.slides[index];
                      final bool isSelected = editorState.currentSlideIndex == index;

                      return _SlideThumbnailCard(
                        key: ValueKey(slide.id),
                        slide: slide,
                        displayIndex: index + 1,
                        isSelected: isSelected,
                        onTap: () => editorNotifier.selectSlide(index),
                        onDuplicate: () => presNotifier.duplicateSlide(index),
                        onDelete: () => presNotifier.deleteSlide(index),
                      );
                    },
                  )
                : _buildOutlineView(presentation.slides, editorState.currentSlideIndex, editorNotifier),
          ),
        ],
      ),
    );
  }

  Widget _buildPaneTab(String label, bool isActive, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          color: isActive ? Colors.white : Colors.transparent,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive ? AppColors.text : const Color(0xFF555555),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOutlineView(List<Slide> slides, int currentIdx, EditorController notifier) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: slides.length,
      itemBuilder: (context, index) {
        final slide = slides[index];
        final title = slide.elements.isNotEmpty && slide.elements.first.text.isNotEmpty
            ? slide.elements.first.text
            : 'Slide ${index + 1}';

        return ListTile(
          dense: true,
          selected: currentIdx == index,
          selectedTileColor: AppColors.activeTab,
          leading: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
          title: Text(title, style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12)),
          onTap: () => notifier.selectSlide(index),
        );
      },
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

  const _SlideThumbnailCard({
    super.key,
    required this.slide,
    required this.displayIndex,
    required this.isSelected,
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Slide number
          SizedBox(
            width: 22,
            child: Text(
              '$displayIndex',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.text : const Color(0xFF555555),
              ),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 8),

          // Real Miniature Preview Box
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(2.0),
                  border: Border.all(
                    color: isSelected ? AppColors.selectedOrange : const Color(0xFF8DB2E3),
                    width: isSelected ? 2.5 : 1.0,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRect(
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
                              return Positioned(
                                left: el.x,
                                top: el.y,
                                width: el.width,
                                height: el.height,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  child: Text(
                                    el.text.isNotEmpty ? el.text : el.placeholderHint,
                                    style: TextStyle(
                                      fontFamily: 'Calibri',
                                      fontSize: el.fontSize,
                                      fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
                                      color: el.text.isNotEmpty ? AppColors.text : const Color(0xFFBBBBBB),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),

                      // Context Menu button on top right of thumbnail
                      Positioned(
                        top: 2,
                        right: 2,
                        child: PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, size: 14, color: Color(0xFF777777)),
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'dup', child: Text('Duplicate Slide')),
                            PopupMenuItem(value: 'del', child: Text('Delete Slide')),
                          ],
                          onSelected: (val) {
                            if (val == 'dup') onDuplicate();
                            if (val == 'del') onDelete();
                          },
                        ),
                      ),
                    ],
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
