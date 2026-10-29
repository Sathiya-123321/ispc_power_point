import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ribbon_group_box.dart';
import '../../core/widgets/ribbon_large_button.dart';
import '../../core/widgets/ribbon_small_button.dart';
import '../../core/widgets/ribbon_dropdown.dart';
import '../../core/widgets/gallery_strip.dart';
import '../../data/models/slide.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/ribbon_controller.dart';

class RibbonHost extends ConsumerWidget {
  const RibbonHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ribbonState = ref.watch(ribbonControllerProvider);

    return Container(
      height: 128,
      color: AppColors.ribbon,
      child: _buildRibbonContent(ribbonState.activeTab, ref, context),
    );
  }

  Widget _buildRibbonContent(String tab, WidgetRef ref, BuildContext context) {
    switch (tab) {
      case 'Home':
        return const _HomeRibbon();
      default:
        return Center(
          child: Text(
            '$tab Ribbon Tab',
            style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 13, color: Color(0xFF555555)),
          ),
        );
    }
  }
}

class _HomeRibbon extends ConsumerStatefulWidget {
  const _HomeRibbon();

  @override
  ConsumerState<_HomeRibbon> createState() => _HomeRibbonState();
}

class _HomeRibbonState extends ConsumerState<_HomeRibbon> {
  String _selectedQuickStyle = '1';

  void _showFindDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Find', style: TextStyle(fontFamily: 'Segoe UI', fontSize: 14, fontWeight: FontWeight.bold)),
        content: const TextField(
          decoration: InputDecoration(hintText: 'Enter text to find...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Find Next')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showReplaceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace', style: TextStyle(fontFamily: 'Segoe UI', fontSize: 14, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            TextField(decoration: InputDecoration(hintText: 'Find what...')),
            SizedBox(height: 8),
            TextField(decoration: InputDecoration(hintText: 'Replace with...')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Replace All')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    final selectedElement = presNotifier.getElement(
      editorState.currentSlideIndex,
      editorState.selectedElementId,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Clipboard Group
          RibbonGroupBox(
            title: 'Clipboard',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RibbonLargeButton(
                  label: 'Paste',
                  svgPath: 'assets/icons/paste.svg',
                  hasDropdown: true,
                  onPressed: () {},
                ),
                const SizedBox(width: 4),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RibbonSmallButton(
                      label: 'Cut',
                      svgPath: 'assets/icons/cut.svg',
                      onPressed: () {},
                    ),
                    RibbonSmallButton(
                      label: 'Copy',
                      svgPath: 'assets/icons/copy.svg',
                      onPressed: () {},
                    ),
                    RibbonSmallButton(
                      label: 'Format Painter',
                      svgPath: 'assets/icons/format_painter.svg',
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Slides Group
          RibbonGroupBox(
            title: 'Slides',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RibbonLargeButton(
                  label: 'New Slide',
                  svgPath: 'assets/icons/new_slide.svg',
                  hasDropdown: true,
                  onPressed: () => presNotifier.addSlide(insertAfterIndex: editorState.currentSlideIndex),
                ),
                const SizedBox(width: 4),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RibbonSmallButton(
                      label: 'Layout',
                      svgPath: 'assets/icons/layout.svg',
                      hasDropdown: true,
                      onPressed: () => presNotifier.changeSlideLayout(editorState.currentSlideIndex, SlideLayoutType.titleAndContent),
                    ),
                    RibbonSmallButton(
                      label: 'Reset',
                      icon: Icons.refresh,
                      onPressed: () => presNotifier.resetSlide(editorState.currentSlideIndex),
                    ),
                    RibbonSmallButton(
                      label: 'Delete',
                      icon: Icons.delete_outline,
                      onPressed: () => presNotifier.deleteSlide(editorState.currentSlideIndex),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 3. Font Group
          RibbonGroupBox(
            title: 'Font',
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Font Family
                    RibbonDropdown<String>(
                      value: selectedElement?.fontFamily ?? 'Calibri',
                      items: const [
                        DropdownMenuItem(value: 'Calibri', child: Text('Calibri')),
                        DropdownMenuItem(value: 'Segoe UI', child: Text('Segoe UI')),
                        DropdownMenuItem(value: 'Arial', child: Text('Arial')),
                        DropdownMenuItem(value: 'Times New Roman', child: Text('Times New Roman')),
                      ],
                      onChanged: selectedElement != null
                          ? (v) => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, fontFamily: v)
                          : null,
                      width: 100,
                    ),
                    const SizedBox(width: 4),
                    // Font Size
                    RibbonDropdown<double>(
                      value: [18.0, 20.0, 24.0, 32.0, 44.0].contains(selectedElement?.fontSize) ? selectedElement?.fontSize : 24.0,
                      items: const [
                        DropdownMenuItem(value: 18.0, child: Text('18')),
                        DropdownMenuItem(value: 20.0, child: Text('20')),
                        DropdownMenuItem(value: 24.0, child: Text('24')),
                        DropdownMenuItem(value: 32.0, child: Text('32')),
                        DropdownMenuItem(value: 44.0, child: Text('44')),
                      ],
                      onChanged: selectedElement != null
                          ? (v) => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, fontSize: v)
                          : null,
                      width: 52,
                    ),
                    const SizedBox(width: 4),
                    // Grow Font
                    RibbonSmallButton(
                      label: 'A^',
                      icon: Icons.arrow_upward,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, fontSize: (selectedElement.fontSize + 2).clamp(8.0, 96.0))
                          : null,
                    ),
                    // Shrink Font
                    RibbonSmallButton(
                      label: 'Av',
                      icon: Icons.arrow_downward,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, fontSize: (selectedElement.fontSize - 2).clamp(8.0, 96.0))
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    // Bold
                    RibbonSmallButton(
                      label: 'B',
                      icon: Icons.format_bold,
                      isToggled: selectedElement?.isBold ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isBold: !selectedElement.isBold)
                          : null,
                    ),
                    // Italic
                    RibbonSmallButton(
                      label: 'I',
                      icon: Icons.format_italic,
                      isToggled: selectedElement?.isItalic ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isItalic: !selectedElement.isItalic)
                          : null,
                    ),
                    // Underline
                    RibbonSmallButton(
                      label: 'U',
                      icon: Icons.format_underlined,
                      isToggled: selectedElement?.isUnderline ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isUnderline: !selectedElement.isUnderline)
                          : null,
                    ),
                    // Strikethrough
                    RibbonSmallButton(
                      label: 'S',
                      icon: Icons.strikethrough_s,
                      isToggled: selectedElement?.isStrikethrough ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isStrikethrough: !selectedElement.isStrikethrough)
                          : null,
                    ),
                    // Shadow
                    RibbonSmallButton(
                      label: 'S`',
                      icon: Icons.layers_outlined,
                      isToggled: selectedElement?.hasShadow ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, hasShadow: !selectedElement.hasShadow)
                          : null,
                    ),
                    // Spacing
                    RibbonSmallButton(
                      label: 'AV',
                      icon: Icons.space_bar,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, letterSpacing: selectedElement.letterSpacing == 0.0 ? 3.0 : 0.0)
                          : null,
                    ),
                    // Case
                    RibbonSmallButton(
                      label: 'Aa',
                      icon: Icons.text_fields,
                      onPressed: selectedElement != null
                          ? () {
                              final current = selectedElement.text;
                              final newText = current == current.toUpperCase() ? current.toLowerCase() : current.toUpperCase();
                              presNotifier.updateElementText(editorState.currentSlideIndex, selectedElement.id, newText);
                            }
                          : null,
                    ),
                    // Font Color
                    RibbonSmallButton(
                      label: 'A',
                      icon: Icons.format_color_text,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, fontColor: selectedElement.fontColor == AppColors.mainButton ? Colors.black : AppColors.mainButton)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 4. Paragraph Group
          RibbonGroupBox(
            title: 'Paragraph',
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_list_bulleted,
                      isToggled: selectedElement?.isBullet ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isBullet: !selectedElement.isBullet, isNumbered: false)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_list_numbered,
                      isToggled: selectedElement?.isNumbered ?? false,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isNumbered: !selectedElement.isNumbered, isBullet: false)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_indent_decrease,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementBounds(editorState.currentSlideIndex, selectedElement.id, x: selectedElement.x - 10)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_indent_increase,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementBounds(editorState.currentSlideIndex, selectedElement.id, x: selectedElement.x + 10)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_line_spacing,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, lineSpacing: selectedElement.lineSpacing == 1.2 ? 1.8 : 1.2)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.text_rotation_none,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, isVerticalText: !selectedElement.isVerticalText)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_align_left,
                      isToggled: selectedElement?.alignment == TextAlign.left,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, alignment: TextAlign.left)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_align_center,
                      isToggled: selectedElement?.alignment == TextAlign.center,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, alignment: TextAlign.center)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_align_right,
                      isToggled: selectedElement?.alignment == TextAlign.right,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, alignment: TextAlign.right)
                          : null,
                    ),
                    RibbonSmallButton(
                      label: '',
                      icon: Icons.format_align_justify,
                      isToggled: selectedElement?.alignment == TextAlign.justify,
                      onPressed: selectedElement != null
                          ? () => presNotifier.updateElementFormatting(editorState.currentSlideIndex, selectedElement.id, alignment: TextAlign.justify)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 5. Drawing Group
          RibbonGroupBox(
            title: 'Drawing',
            child: Row(
              children: [
                GalleryStrip(
                  width: 140,
                  height: 80,
                  selectedId: _selectedQuickStyle,
                  onSelected: (id) => setState(() => _selectedQuickStyle = id),
                  items: [
                    _buildGalleryItem('1', const Color(0xFFD24726)),
                    _buildGalleryItem('2', const Color(0xFF2B579A)),
                    _buildGalleryItem('3', const Color(0xFF107C41)),
                    _buildGalleryItem('4', const Color(0xFFE38800)),
                  ],
                ),
                const SizedBox(width: 4),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RibbonSmallButton(
                      label: 'Format Pane',
                      icon: Icons.format_shapes,
                      onPressed: () => editorNotifier.toggleFormatTextPane(true),
                    ),
                    RibbonSmallButton(
                      label: 'Shape Fill',
                      icon: Icons.format_color_fill,
                      onPressed: () {},
                    ),
                    RibbonSmallButton(
                      label: 'Shape Outline',
                      icon: Icons.border_color,
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 6. Editing Group
          RibbonGroupBox(
            title: 'Editing',
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RibbonSmallButton(
                  label: 'Find',
                  icon: Icons.search,
                  onPressed: () => _showFindDialog(context),
                ),
                RibbonSmallButton(
                  label: 'Replace',
                  icon: Icons.find_replace,
                  onPressed: () => _showReplaceDialog(context),
                ),
                RibbonSmallButton(
                  label: 'Select',
                  icon: Icons.select_all,
                  onPressed: () {
                    final currentSlide = ref.read(presentationControllerProvider).slides[editorState.currentSlideIndex];
                    if (currentSlide.elements.isNotEmpty) {
                      editorNotifier.selectElement(currentSlide.elements.first.id);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  GalleryStripItem _buildGalleryItem(String id, Color color) {
    return GalleryStripItem(
      id: id,
      child: Container(
        width: 28,
        height: 56,
        color: color,
      ),
    );
  }
}
