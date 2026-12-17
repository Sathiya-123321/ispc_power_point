import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ribbon_group_box.dart';
import '../../core/widgets/ribbon_large_button.dart';
import '../../core/widgets/ribbon_small_button.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/ribbon_controller.dart';
import 'canvas/shape_painter.dart';
import 'dialogs/replace_dialog.dart';
import 'ribbon/dropdown_menu_items.dart';
import 'ribbon/shapes_gallery_menu.dart';
import 'ribbon/insert_tab.dart';
import 'ribbon/design_tab.dart';
import 'ribbon/transition_tab.dart';
import 'ribbon/animations_tab.dart';
import 'ribbon/help_tab.dart';
import 'ribbon/record_tab.dart';
import 'ribbon/slideshow_tab.dart';
import 'ribbon/review_tab.dart';
import 'ribbon/view_tab.dart';

class RibbonHost extends ConsumerWidget {
  const RibbonHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ribbonState = ref.watch(ribbonControllerProvider);

    if (ribbonState.activeTab == 'File') {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      height: 132,
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: AppColors.ribbon,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: _buildRibbonContent(ribbonState.activeTab, ref, context),
    );
  }

  Widget _buildRibbonContent(String tab, WidgetRef ref, BuildContext context) {
    switch (tab) {
      case 'File':
      case 'Home':
        return const _HomeRibbon();
      case 'Insert':
        return const InsertTab();
      case 'Design':
        return const DesignTab();
      case 'Transitions':
        return const TransitionTab();
      case 'Animations':
        return const AnimationsTab();
      case 'Slide Show':
        return const SlideshowTab();
      case 'Record':
        return const RecordTab();
      case 'Review':
        return const ReviewTab();
      case 'View':
        return const ViewTab();
      case 'Help':
        return const HelpTab();
      default:
        return const _HomeRibbon();
    }
  }
}

/// Renders one full ribbon tab at desktop density so the mobile command
/// sheet can pan through every command without shrinking the buttons.
class RibbonTabPanel extends ConsumerWidget {
  final String tab;
  final double width;

  const RibbonTabPanel({super.key, required this.tab, this.width = 1600});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: width,
      height: 132,
      child: RibbonHost()._buildRibbonContent(
        tab == 'File' ? 'Home' : tab,
        ref,
        context,
      ),
    );
  }
}

class _HomeRibbon extends ConsumerStatefulWidget {
  const _HomeRibbon();

  @override
  ConsumerState<_HomeRibbon> createState() => _HomeRibbonState();
}

class _HomeRibbonState extends ConsumerState<_HomeRibbon> {
  late TextEditingController _fontSizeController;
  bool _fontSizeHasFocus = false;
  int _shapeGalleryRowOffset =
      0; // For Up/Down scrolling in the 3-row mini shapes gallery
  final List<String> _recentlyUsedShapes = [
    'Rectangle',
    'Oval',
    'Rounded Rectangle',
    'Line',
  ];

  final List<String> _miniGalleryShapes = [
    'Rectangle',
    'Rounded Rectangle',
    'Oval',
    'Triangle',
    'Diamond',
    'Line',
    'Arrow Line',
    'Right Arrow',
    'Left Arrow',
    'Star 5-Point',
    'Speech Bubble',
    'Heart',
  ];

  final List<String> _fontFamilies = [
    'Calibri',
    'Arial',
    'Segoe UI',
    'Times New Roman',
    'Cambria',
    'Verdana',
    'Tahoma',
    'Georgia',
    'Courier New',
    'Comic Sans MS',
    'Impact',
    'Consolas',
  ];

  final List<double> _fontSizes = [
    8,
    9,
    10,
    11,
    12,
    14,
    16,
    18,
    20,
    24,
    28,
    32,
    36,
    40,
    44,
    48,
    54,
    60,
    72,
    80,
    96,
  ];

  static const _swatches = <Color>[
    Colors.black,
    Color(0xFF1F497D),
    Color(0xFFD24726),
    Color(0xFF2E7D52),
    Color(0xFF7030A0),
    Color(0xFF00B0F0),
    Color(0xFFFFC000),
    Colors.grey,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.purple,
    Colors.white,
    Color(0xFFFFD700),
    Color(0xFFFF69B4),
    Color(0xFF40E0D0),
  ];

  @override
  void initState() {
    super.initState();
    _fontSizeController = TextEditingController(text: '24');
  }

  @override
  void dispose() {
    _fontSizeController.dispose();
    super.dispose();
  }

  void _applyFontSize(double size, int slideIndex, String elementId) {
    ref
        .read(presentationControllerProvider.notifier)
        .updateElementFormatting(
          slideIndex,
          elementId,
          fontSize: size.clamp(8.0, 96.0),
        );
  }

  SlideElement? _targetElement(
    int slideIndex,
    SlideElement? selected,
    Presentation presentation,
  ) {
    if (selected != null) return selected;
    if (slideIndex < 0 || slideIndex >= presentation.slides.length) return null;
    final elements = presentation.slides[slideIndex].elements;
    return elements.isEmpty ? null : elements.first;
  }

  void _showFontDialog(BuildContext context, int slideIndex, SlideElement el) {
    final notifier = ref.read(presentationControllerProvider.notifier);
    String family = _fontFamilies.contains(el.fontFamily)
        ? el.fontFamily
        : 'Calibri';
    double size = el.fontSize.clamp(8.0, 96.0);
    bool bold = el.isBold;
    bool italic = el.isItalic;
    bool underline = el.isUnderline;
    Color color = el.fontColor;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Font',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: family,
                  decoration: const InputDecoration(
                    labelText: 'Font',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _fontFamilies
                      .map(
                        (font) => DropdownMenuItem(
                          value: font,
                          child: Text(font, style: TextStyle(fontFamily: font)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setDialogState(() => family = value);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<double>(
                  initialValue: _fontSizes.contains(size) ? size : 24.0,
                  decoration: const InputDecoration(
                    labelText: 'Size',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _fontSizes
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text('${value.toInt()}'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setDialogState(() => size = value);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _dialogToggle(
                      'B',
                      bold,
                      () => setDialogState(() => bold = !bold),
                      bold: true,
                    ),
                    _dialogToggle(
                      'I',
                      italic,
                      () => setDialogState(() => italic = !italic),
                      italic: true,
                    ),
                    _dialogToggle(
                      'U',
                      underline,
                      () => setDialogState(() => underline = !underline),
                      underline: true,
                    ),
                    const Spacer(),
                    ..._swatches
                        .take(6)
                        .map(
                          (swatch) => InkWell(
                            onTap: () => setDialogState(() => color = swatch),
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: swatch,
                                border: Border.all(
                                  color: color == swatch
                                      ? AppColors.accent
                                      : AppColors.borderStrong,
                                  width: color == swatch ? 2 : 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                notifier.updateElementFormatting(
                  slideIndex,
                  el.id,
                  fontFamily: family,
                  fontSize: size,
                  isBold: bold,
                  isItalic: italic,
                  isUnderline: underline,
                  fontColor: color,
                );
                Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogToggle(
    String label,
    bool active,
    VoidCallback onTap, {
    bool bold = false,
    bool italic = false,
    bool underline = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        margin: const EdgeInsets.only(right: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.accentTint : Colors.white,
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            decoration: underline ? TextDecoration.underline : null,
          ),
        ),
      ),
    );
  }

  void _showParagraphDialog(
    BuildContext context,
    int slideIndex,
    SlideElement el,
  ) {
    final notifier = ref.read(presentationControllerProvider.notifier);
    TextAlign alignment = el.alignment;
    bool bullet = el.isBullet;
    bool numbered = el.isNumbered;
    double spacing = el.lineSpacing;
    double indent = el.x;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Paragraph',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 330,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<TextAlign>(
                  initialValue: alignment,
                  decoration: const InputDecoration(
                    labelText: 'Alignment',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: TextAlign.left,
                      child: Text('Left'),
                    ),
                    DropdownMenuItem(
                      value: TextAlign.center,
                      child: Text('Centered'),
                    ),
                    DropdownMenuItem(
                      value: TextAlign.right,
                      child: Text('Right'),
                    ),
                    DropdownMenuItem(
                      value: TextAlign.justify,
                      child: Text('Justified'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => alignment = value);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _dialogToggle(
                      '•',
                      bullet,
                      () => setDialogState(() {
                        bullet = !bullet;
                        if (bullet) numbered = false;
                      }),
                    ),
                    const SizedBox(width: 4),
                    _dialogToggle(
                      '1.',
                      numbered,
                      () => setDialogState(() {
                        numbered = !numbered;
                        if (numbered) bullet = false;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Line spacing',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                DropdownButton<double>(
                  value: spacing,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 1.0, child: Text('Single')),
                    DropdownMenuItem(value: 1.2, child: Text('1.2')),
                    DropdownMenuItem(value: 1.5, child: Text('1.5')),
                    DropdownMenuItem(value: 2.0, child: Text('Double')),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => spacing = value);
                  },
                ),
                const Text(
                  'Indent (px)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Slider(
                  min: 0,
                  max: 400,
                  divisions: 40,
                  value: indent,
                  label: indent.toInt().toString(),
                  onChanged: (value) => setDialogState(() => indent = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                notifier.updateElementFormatting(
                  slideIndex,
                  el.id,
                  alignment: alignment,
                  isBullet: bullet,
                  isNumbered: numbered,
                  lineSpacing: spacing,
                );
                notifier.updateElementBounds(slideIndex, el.id, x: indent);
                Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  void _showVerticalAlignMenu(
    BuildContext context,
    int slideIndex,
    SlideElement el,
  ) {
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(300, 130, 0, 0),
      items: const [
        PopupMenuItem(value: 'top', child: Text('Align Top')),
        PopupMenuItem(value: 'middle', child: Text('Align Middle')),
        PopupMenuItem(value: 'bottom', child: Text('Align Bottom')),
      ],
    ).then((value) {
      if (value != null) {
        ref
            .read(presentationControllerProvider.notifier)
            .updateElementAppearance(
              slideIndex,
              el.id,
              verticalAlignment: value,
            );
      }
    });
  }

  void _convertToSmartArt(int slideIndex, SlideElement? el) {
    final notifier = ref.read(presentationControllerProvider.notifier);
    if (el != null) {
      final words = el.text
          .trim()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .toList();
      final steps = words.length >= 3
          ? words.take(5).toList()
          : const ['Start', 'Process', 'Finish'];
      notifier.convertElementToSmartArt(slideIndex, el.id, steps);
      return;
    }
    final id = const Uuid().v4();
    notifier.addElement(
      slideIndex,
      SlideElement(
        id: id,
        type: SlideElementType.smartart,
        x: 180,
        y: 220,
        width: 440,
        height: 160,
        text: 'Process',
        smartArtSteps: const ['Start', 'Process', 'Finish'],
      ),
    );
    ref.read(editorControllerProvider.notifier).selectElement(id);
  }

  void _showColumnsMenu(BuildContext context, int slideIndex, SlideElement el) {
    showMenu<int>(
      context: context,
      position: const RelativeRect.fromLTRB(400, 130, 0, 0),
      items: const [
        PopupMenuItem(value: 1, child: Text('One column')),
        PopupMenuItem(value: 2, child: Text('Two columns')),
        PopupMenuItem(value: 3, child: Text('Three columns')),
        PopupMenuItem(value: 4, child: Text('Four columns')),
      ],
    ).then((value) {
      if (value != null) {
        ref
            .read(presentationControllerProvider.notifier)
            .updateElementAppearance(slideIndex, el.id, textColumns: value);
      }
    });
  }

  void _showFormatShapeDialog(
    BuildContext context,
    int slideIndex,
    SlideElement el,
  ) {
    final notifier = ref.read(presentationControllerProvider.notifier);
    Color fill = el.fillColor;
    Color outline = el.outlineColor;
    String effect = el.effectStyle;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Format Shape',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fill',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                _swatchRow(fill, (color) => setDialogState(() => fill = color)),
                const SizedBox(height: 12),
                const Text(
                  'Outline',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                _swatchRow(
                  outline,
                  (color) => setDialogState(() => outline = color),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Effects',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                DropdownButton<String>(
                  value: effect,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('None')),
                    DropdownMenuItem(value: 'shadow', child: Text('Shadow')),
                    DropdownMenuItem(value: 'soft', child: Text('Soft shadow')),
                    DropdownMenuItem(value: 'glow', child: Text('Glow')),
                    DropdownMenuItem(value: 'bevel', child: Text('Bevel')),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => effect = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                notifier.updateElementAppearance(
                  slideIndex,
                  el.id,
                  fillColor: fill,
                  outlineColor: outline,
                  effectStyle: effect,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _swatchRow(Color selected, ValueChanged<Color> onSelected) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: _swatches
          .map(
            (color) => InkWell(
              onTap: () => onSelected(color),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(
                    color: color == selected
                        ? AppColors.accent
                        : AppColors.borderStrong,
                    width: color == selected ? 2 : 1,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  void _showQuickStylesGallery(
    BuildContext context,
    int slideIndex,
    SlideElement el,
  ) {
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(520, 130, 0, 0),
      items: const [
        PopupMenuItem(value: 'none', child: Text('No Style')),
        PopupMenuItem(value: 'office', child: Text('Office')),
        PopupMenuItem(value: 'subtle', child: Text('Subtle')),
        PopupMenuItem(value: 'emphasis', child: Text('Emphasis')),
        PopupMenuItem(value: 'accent', child: Text('Accent 1')),
      ],
    ).then((style) {
      if (style == null) return;
      final notifier = ref.read(presentationControllerProvider.notifier);
      Color fill = const Color(0x804472C4);
      Color outline = const Color(0xFF2E5B9A);
      Color fontColor = const Color(0xFF111111);
      String effect = 'none';
      bool bold = false;
      switch (style) {
        case 'office':
          effect = 'shadow';
          break;
        case 'subtle':
          fill = const Color(0x80E7E6E6);
          outline = const Color(0xFF808080);
          break;
        case 'emphasis':
          fill = const Color(0x80FFC000);
          outline = const Color(0xFF9C6500);
          bold = true;
          effect = 'bevel';
          break;
        case 'accent':
          fill = const Color(0x80D24726);
          outline = const Color(0xFFA62E15);
          fontColor = Colors.white;
          effect = 'soft';
          break;
      }
      notifier.updateElementAppearance(
        slideIndex,
        el.id,
        fillColor: fill,
        outlineColor: outline,
        effectStyle: effect,
      );
      notifier.updateElementFormatting(
        slideIndex,
        el.id,
        fontColor: fontColor,
        isBold: bold,
        hasShadow: effect != 'none',
      );
    });
  }

  void _showShapeEffectsMenu(
    BuildContext context,
    int slideIndex,
    SlideElement el,
  ) {
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(620, 130, 0, 0),
      items: const [
        PopupMenuItem(value: 'none', child: Text('No Effects')),
        PopupMenuItem(value: 'shadow', child: Text('Outer Shadow')),
        PopupMenuItem(value: 'soft', child: Text('Soft Shadow')),
        PopupMenuItem(value: 'glow', child: Text('Glow')),
        PopupMenuItem(value: 'bevel', child: Text('Bevel')),
      ],
    ).then((effect) {
      if (effect == null) return;
      final notifier = ref.read(presentationControllerProvider.notifier);
      notifier.updateElementAppearance(slideIndex, el.id, effectStyle: effect);
      notifier.updateElementFormatting(
        slideIndex,
        el.id,
        hasShadow: effect != 'none',
      );
    });
  }

  void _openTemplates(BuildContext context) {
    GoRouter.of(context).go('/template-gallery');
  }

  // Dropdown dialogs & menus
  void _showPasteMenu(
    BuildContext context,
    int slideIndex,
    SlideElement? selectedElement,
  ) {
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          Positioned(
            left: 8,
            top: 130,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(2),
              child: Container(
                width: 210,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.borderStrong),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DropdownMenuSection(title: 'Clipboard Options'),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.paste, size: 14),
                      label: '<u>P</u>aste',
                      shortcut: 'Ctrl+V',
                      onTap: () {
                        Navigator.pop(ctx);
                        _handlePaste(slideIndex, selectedElement);
                      },
                    ),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.text_format, size: 14),
                      label: 'Paste <u>S</u>pecial...',
                      onTap: () {
                        Navigator.pop(ctx);
                        _handlePaste(slideIndex, selectedElement);
                      },
                    ),
                    const DropdownMenuItemRow(
                      icon: Icon(Icons.link, size: 14),
                      label: 'Paste as <u>H</u>yperlink',
                      isEnabled: false,
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.copy, size: 14),
                      label: '<u>D</u>uplicate',
                      shortcut: 'Ctrl+D',
                      isEnabled: selectedElement != null,
                      onTap: () {
                        Navigator.pop(ctx);
                        if (selectedElement != null) {
                          presNotifier.addElement(
                            slideIndex,
                            selectedElement.copyWith(
                              id: const Uuid().v4(),
                              x: (selectedElement.x + 20).clamp(0, 700),
                              y: (selectedElement.y + 20).clamp(0, 500),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handlePaste(int slideIndex, SlideElement? selectedElement) {
    final editorState = ref.read(editorControllerProvider);
    final presentation = ref.read(presentationControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    // Prefer the snapshot so copied/cut objects can be pasted onto another
    // slide (and after a cut, when the source object no longer exists).
    SlideElement? source = editorState.clipboardElement;
    final clipId = editorState.clipboardElementId;
    if (source == null && clipId != null) {
      for (final slide in presentation.slides) {
        for (final element in slide.elements) {
          if (element.id == clipId) {
            source = element;
            break;
          }
        }
        if (source != null) break;
      }
    }
    source ??= selectedElement;
    if (source == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nothing to paste. Copy an object first.'),
          duration: Duration(milliseconds: 1200),
        ),
      );
      return;
    }

    final copy = source.copyWith(
      id: const Uuid().v4(),
      x: (source.x + 20).clamp(0.0, 700.0),
      y: (source.y + 20).clamp(0.0, 500.0),
    );
    presNotifier.addElement(slideIndex, copy);
    ref.read(editorControllerProvider.notifier).selectElement(copy.id);
  }

  void _showSelectMenu(BuildContext context, int slideIndex) {
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presentation = ref.read(presentationControllerProvider);

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          Positioned(
            left: 800,
            top: 130,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(2),
              child: Container(
                width: 190,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.borderStrong),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DropdownMenuSection(title: 'Select'),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.select_all, size: 14),
                      label: 'Select <u>A</u>ll',
                      shortcut: 'Ctrl+A',
                      onTap: () {
                        Navigator.pop(ctx);
                        final slide = presentation.slides[slideIndex];
                        if (slide.elements.isNotEmpty) {
                          editorNotifier.selectElement(slide.elements.first.id);
                        }
                      },
                    ),
                    const DropdownMenuItemRow(
                      icon: Icon(Icons.touch_app, size: 14),
                      label: 'Select <u>O</u>bjects',
                      isChecked: true,
                    ),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.layers, size: 14),
                      label: 'Selection <u>P</u>ane...',
                      onTap: () {
                        Navigator.pop(ctx);
                        editorNotifier.toggleSelectionPane(true);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReplaceMenu(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          Positioned(
            left: 770,
            top: 130,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(2),
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.borderStrong),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DropdownMenuSection(title: 'Replace Options'),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.find_replace, size: 14),
                      label: '<u>R</u>eplace...',
                      shortcut: 'Ctrl+H',
                      onTap: () {
                        Navigator.pop(ctx);
                        _openRealReplaceDialog(context);
                      },
                    ),
                    DropdownMenuItemRow(
                      icon: const Icon(Icons.font_download_outlined, size: 14),
                      label: 'Replace <u>F</u>onts...',
                      onTap: () {
                        Navigator.pop(ctx);
                        _openReplaceFontsDialog(context);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openRealReplaceDialog(BuildContext context) {
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    showDialog(
      context: context,
      builder: (ctx) => ReplaceDialog(
        onFindNext: (find, matchCase, wholeWords) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Finding next "$find"...'),
              duration: const Duration(milliseconds: 600),
            ),
          );
        },
        onReplace: (find, replace, matchCase, wholeWords, allSlides) {
          presNotifier.replaceTextAcrossAllSlides(
            find: find,
            replace: replace,
            matchCase: matchCase,
            wholeWords: wholeWords,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Replaced "$find" with "$replace"'),
              duration: const Duration(milliseconds: 800),
            ),
          );
        },
        onReplaceAll: (find, replace, matchCase, wholeWords) {
          presNotifier.replaceTextAcrossAllSlides(
            find: find,
            replace: replace,
            matchCase: matchCase,
            wholeWords: wholeWords,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'All occurrences of "$find" replaced with "$replace"',
              ),
              duration: const Duration(milliseconds: 1000),
            ),
          );
        },
      ),
    );
  }

  void _openReplaceFontsDialog(BuildContext context) {
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    showDialog(
      context: context,
      builder: (ctx) => ReplaceFontsDialog(
        availableFonts: _fontFamilies,
        currentFont: 'Calibri',
        onReplaceFont: (replaceFont, withFont) {
          presNotifier.replaceFontAcrossAllSlides(
            replaceFont: replaceFont,
            withFont: withFont,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Replaced font "$replaceFont" with "$withFont" across all slides.',
              ),
              duration: const Duration(milliseconds: 1000),
            ),
          );
        },
      ),
    );
  }

  void _showFullShapesGallery(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          Positioned(
            left: 490,
            top: 130,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(3),
              child: ShapesGalleryMenu(
                recentlyUsed: _recentlyUsedShapes,
                onShapeSelected: (shape) {
                  _onShapeClicked(shape);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onShapeClicked(String shape) {
    if (!_recentlyUsedShapes.contains(shape)) {
      setState(() {
        _recentlyUsedShapes.insert(0, shape);
        if (_recentlyUsedShapes.length > 6) _recentlyUsedShapes.removeLast();
      });
    }
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorState = ref.read(editorControllerProvider);

    // Set active drawing shape or insert centered
    const double defW = 160.0;
    const double defH = 100.0;
    final uuid = const Uuid().v4();
    presNotifier.addElement(
      editorState.currentSlideIndex,
      SlideElement(
        id: uuid,
        type: SlideElementType.shape,
        x: (800.0 - defW) / 2,
        y: (600.0 - defH) / 2,
        width: defW,
        height: defH,
        text: shape,
      ),
    );
    editorNotifier.selectElement(uuid);
  }

  void _showColorPalette(
    BuildContext context,
    int slideIndex,
    SlideElement el, {
    bool isFill = false,
    bool isOutline = false,
  }) {
    final title = isFill
        ? 'Shape Fill'
        : isOutline
        ? 'Shape Outline'
        : 'Font Color';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _swatches
              .map(
                (color) => InkWell(
                  onTap: () {
                    final notifier = ref.read(
                      presentationControllerProvider.notifier,
                    );
                    if (isFill) {
                      notifier.updateElementAppearance(
                        slideIndex,
                        el.id,
                        fillColor: color,
                      );
                    } else if (isOutline) {
                      notifier.updateElementAppearance(
                        slideIndex,
                        el.id,
                        outlineColor: color,
                      );
                    } else {
                      notifier.updateElementFormatting(
                        slideIndex,
                        el.id,
                        fontColor: color,
                      );
                    }
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color,
                      border: Border.all(color: Colors.black26),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  void _showCaseMenu(BuildContext context, int slideIndex, SlideElement el) {
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(300, 130, 0, 0),
      items: const [
        PopupMenuItem(value: 'sentence', child: Text('Sentence case.')),
        PopupMenuItem(value: 'lowercase', child: Text('lowercase')),
        PopupMenuItem(value: 'uppercase', child: Text('UPPERCASE')),
        PopupMenuItem(value: 'capitalize', child: Text('Capitalize Each Word')),
        PopupMenuItem(value: 'toggle', child: Text('tOGGLE cASE')),
      ],
    ).then((val) {
      if (val == null) return;
      final text = el.text;
      String newText = text;
      if (val == 'sentence') {
        newText = text.isEmpty
            ? ''
            : text[0].toUpperCase() +
                  (text.length > 1 ? text.substring(1).toLowerCase() : '');
      } else if (val == 'lowercase') {
        newText = text.toLowerCase();
      } else if (val == 'uppercase') {
        newText = text.toUpperCase();
      } else if (val == 'capitalize') {
        newText = text
            .split(' ')
            .map(
              (w) => w.isNotEmpty
                  ? w[0].toUpperCase() +
                        (w.length > 1 ? w.substring(1).toLowerCase() : '')
                  : '',
            )
            .join(' ');
      } else if (val == 'toggle') {
        newText = text
            .split('')
            .map(
              (c) => c == c.toUpperCase() ? c.toLowerCase() : c.toUpperCase(),
            )
            .join();
      }
      ref
          .read(presentationControllerProvider.notifier)
          .updateElementText(slideIndex, el.id, newText);
    });
  }

  void _showLineSpacingMenu(
    BuildContext context,
    int slideIndex,
    SlideElement el,
  ) {
    showMenu<double>(
      context: context,
      position: const RelativeRect.fromLTRB(400, 130, 0, 0),
      items: const [
        PopupMenuItem(value: 1.0, child: Text('1.0')),
        PopupMenuItem(value: 1.15, child: Text('1.15')),
        PopupMenuItem(value: 1.2, child: Text('1.2 (Default)')),
        PopupMenuItem(value: 1.5, child: Text('1.5')),
        PopupMenuItem(value: 2.0, child: Text('2.0')),
        PopupMenuItem(value: 2.5, child: Text('2.5')),
        PopupMenuItem(value: 3.0, child: Text('3.0')),
      ],
    ).then((val) {
      if (val != null) {
        ref
            .read(presentationControllerProvider.notifier)
            .updateElementFormatting(slideIndex, el.id, lineSpacing: val);
      }
    });
  }

  Widget _ribbonBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
    String label = '',
    bool isToggled = false,
    bool alwaysEnabled = false,
    bool hasDropdown = false,
  }) {
    final enabled = alwaysEnabled || onTap != null;
    return ExcludeFocus(
      excluding: true,
      child: Tooltip(
        message: tooltip,
        preferBelow: true,
        waitDuration: const Duration(milliseconds: 600),
        child: RibbonSmallButton(
          label: label,
          icon: icon,
          hasDropdown: hasDropdown,
          isToggled: isToggled,
          isEnabled: enabled,
          onPressed: onTap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presentation = ref.watch(presentationControllerProvider);

    final slideIndex = editorState.currentSlideIndex;
    final activeId = editorState.lastSelectedElementId;
    final selectedElement = presNotifier.getElement(slideIndex, activeId);
    final isEnabled = selectedElement != null;
    final targetElement = _targetElement(
      slideIndex,
      selectedElement,
      presentation,
    );

    final currentFont = selectedElement?.fontFamily ?? 'Calibri';
    final currentSize = selectedElement?.fontSize ?? 24.0;

    if (!_fontSizeHasFocus) {
      final sizeStr = currentSize.toInt().toString();
      if (_fontSizeController.text != sizeStr) {
        _fontSizeController.text = sizeStr;
      }
    }

    // No scrolling: scale down only when the window is narrower than the
    // natural PowerPoint ribbon width. At the default 1366 px window this
    // leaves the ribbon at its designed size.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        height: 128,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ================================================================
            // 1. Clipboard Group
            // ================================================================
            RibbonGroupBox(
              title: 'Clipboard',
              onDialogLauncherPressed: () =>
                  _showPasteMenu(context, slideIndex, selectedElement),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeFocus(
                    excluding: true,
                    child: Tooltip(
                      message: 'Paste (Ctrl+V)',
                      preferBelow: true,
                      waitDuration: const Duration(milliseconds: 600),
                      child: RibbonLargeButton(
                        label: 'Paste',
                        icon: Icons.content_paste,
                        hasDropdown: true,
                        onPressed: () => _showPasteMenu(
                          context,
                          slideIndex,
                          selectedElement,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ribbonBtn(
                        label: 'Cut',
                        icon: Icons.content_cut,
                        tooltip: 'Cut (Ctrl+X)',
                        onTap: isEnabled
                            ? () {
                                editorNotifier.setClipboard(
                                  selectedElement.id,
                                  element: selectedElement,
                                );
                                presNotifier.deleteElement(
                                  slideIndex,
                                  selectedElement.id,
                                );
                                editorNotifier.selectElement(null);
                              }
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Copy',
                        icon: Icons.content_copy,
                        tooltip: 'Copy (Ctrl+C)',
                        onTap: isEnabled
                            ? () {
                                editorNotifier.setClipboard(
                                  selectedElement.id,
                                  element: selectedElement,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied'),
                                    duration: Duration(milliseconds: 500),
                                  ),
                                );
                              }
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Format Painter',
                        icon: Icons.format_paint,
                        tooltip: 'Format Painter',
                        onTap: isEnabled
                            ? () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Format copied – click target to apply',
                                    ),
                                    duration: Duration(milliseconds: 800),
                                  ),
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 2. Slides Group
            // ================================================================
            RibbonGroupBox(
              title: 'Slides',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeFocus(
                    excluding: true,
                    child: Tooltip(
                      message: 'New Slide (Ctrl+M)',
                      preferBelow: true,
                      waitDuration: const Duration(milliseconds: 600),
                      child: RibbonLargeButton(
                        label: 'New Slide',
                        icon: Icons.note_add_outlined,
                        hasDropdown: true,
                        onPressed: () =>
                            presNotifier.addSlide(insertAfterIndex: slideIndex),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeFocus(
                        excluding: true,
                        child: Tooltip(
                          message: 'Layout',
                          preferBelow: true,
                          waitDuration: const Duration(milliseconds: 600),
                          child: RibbonSmallButton(
                            label: 'Layout',
                            icon: Icons.dashboard_customize_outlined,
                            hasDropdown: true,
                            onPressed: () {
                              showMenu<SlideLayoutType>(
                                context: context,
                                position: const RelativeRect.fromLTRB(
                                  160,
                                  168,
                                  0,
                                  0,
                                ),
                                items: const [
                                  PopupMenuItem(
                                    value: SlideLayoutType.titleSlide,
                                    child: Text('Title Slide'),
                                  ),
                                  PopupMenuItem(
                                    value: SlideLayoutType.titleAndContent,
                                    child: Text('Title and Content'),
                                  ),
                                  PopupMenuItem(
                                    value: SlideLayoutType.blank,
                                    child: Text('Blank'),
                                  ),
                                ],
                              ).then((layout) {
                                if (layout != null) {
                                  presNotifier.changeSlideLayout(
                                    slideIndex,
                                    layout,
                                  );
                                }
                              });
                            },
                          ),
                        ),
                      ),
                      _ribbonBtn(
                        label: 'Reset',
                        icon: Icons.refresh,
                        tooltip: 'Reset Slide to default layout',
                        onTap: () => presNotifier.resetSlide(slideIndex),
                        alwaysEnabled: true,
                      ),
                      _ribbonBtn(
                        label: 'Delete',
                        icon: Icons.delete_outline,
                        tooltip: 'Delete Slide',
                        onTap: () => presNotifier.deleteSlide(slideIndex),
                        alwaysEnabled: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 3. Font Group
            // ================================================================
            RibbonGroupBox(
              title: 'Font',
              onDialogLauncherPressed: targetElement != null
                  ? () => _showFontDialog(context, slideIndex, targetElement)
                  : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Font Name Dropdown
                      ExcludeFocus(
                        excluding: true,
                        child: Container(
                          height: 24,
                          width: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: AppColors.borderStrong),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _fontFamilies.contains(currentFont)
                                  ? currentFont
                                  : 'Calibri',
                              isDense: true,
                              icon: const Icon(Icons.arrow_drop_down, size: 16),
                              style: const TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 11,
                                color: Color(0xFF222222),
                              ),
                              items: _fontFamilies
                                  .map(
                                    (font) => DropdownMenuItem(
                                      value: font,
                                      child: Text(
                                        font,
                                        style: TextStyle(
                                          fontFamily: font,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                if (selectedElement != null) {
                                  presNotifier.updateElementFormatting(
                                    slideIndex,
                                    selectedElement.id,
                                    fontFamily: v,
                                  );
                                } else {
                                  final slide = presentation.slides[slideIndex];
                                  if (slide.elements.isNotEmpty) {
                                    final el = slide.elements.first;
                                    editorNotifier.selectElement(el.id);
                                    presNotifier.updateElementFormatting(
                                      slideIndex,
                                      el.id,
                                      fontFamily: v,
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),

                      // Font Size Editable Input + Dropdown
                      Container(
                        height: 24,
                        width: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppColors.borderStrong),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Focus(
                          onFocusChange: (hasFocus) =>
                              setState(() => _fontSizeHasFocus = hasFocus),
                          child: TextField(
                            controller: _fontSizeController,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 11,
                            ),
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                              isDense: true,
                            ),
                            onSubmitted: (val) {
                              final parsed = double.tryParse(val);
                              if (parsed != null && isEnabled) {
                                _applyFontSize(
                                  parsed,
                                  slideIndex,
                                  selectedElement.id,
                                );
                              }
                              setState(() => _fontSizeHasFocus = false);
                            },
                          ),
                        ),
                      ),
                      ExcludeFocus(
                        excluding: true,
                        child: Container(
                          height: 24,
                          width: 18,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              top: BorderSide(color: AppColors.borderStrong),
                              right: BorderSide(color: AppColors.borderStrong),
                              bottom: BorderSide(color: AppColors.borderStrong),
                            ),
                          ),
                          child: PopupMenuButton<double>(
                            icon: const Icon(Icons.arrow_drop_down, size: 14),
                            padding: EdgeInsets.zero,
                            onSelected: (val) {
                              _fontSizeController.text = val.toInt().toString();
                              if (isEnabled) {
                                _applyFontSize(
                                  val,
                                  slideIndex,
                                  selectedElement.id,
                                );
                              }
                            },
                            itemBuilder: (ctx) => _fontSizes
                                .map(
                                  (s) => PopupMenuItem(
                                    value: s,
                                    height: 24,
                                    child: Text(
                                      '${s.toInt()}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),

                      // Grow Font
                      _ribbonBtn(
                        icon: Icons.keyboard_arrow_up,
                        tooltip: 'Grow Font (Ctrl+Shift+>)',
                        onTap: isEnabled
                            ? () => _applyFontSize(
                                selectedElement.fontSize + 2,
                                slideIndex,
                                selectedElement.id,
                              )
                            : null,
                      ),
                      // Shrink Font
                      _ribbonBtn(
                        icon: Icons.keyboard_arrow_down,
                        tooltip: 'Shrink Font (Ctrl+Shift+<)',
                        onTap: isEnabled
                            ? () => _applyFontSize(
                                selectedElement.fontSize - 2,
                                slideIndex,
                                selectedElement.id,
                              )
                            : null,
                      ),
                      // Clear Formatting
                      _ribbonBtn(
                        icon: Icons.format_clear,
                        tooltip: 'Clear All Formatting',
                        onTap: isEnabled
                            ? () {
                                presNotifier.updateElementFormatting(
                                  slideIndex,
                                  selectedElement.id,
                                  fontSize: 24,
                                  isBold: false,
                                  isItalic: false,
                                  isUnderline: false,
                                  isStrikethrough: false,
                                  hasShadow: false,
                                  fontColor: Colors.black,
                                  alignment: TextAlign.left,
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _ribbonBtn(
                        icon: Icons.format_bold,
                        tooltip: 'Bold (Ctrl+B)',
                        isToggled: selectedElement?.isBold ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isBold: !selectedElement.isBold,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_italic,
                        tooltip: 'Italic (Ctrl+I)',
                        isToggled: selectedElement?.isItalic ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isItalic: !selectedElement.isItalic,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_underlined,
                        tooltip: 'Underline (Ctrl+U)',
                        isToggled: selectedElement?.isUnderline ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isUnderline: !selectedElement.isUnderline,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.strikethrough_s,
                        tooltip: 'Strikethrough',
                        isToggled: selectedElement?.isStrikethrough ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isStrikethrough:
                                    !selectedElement.isStrikethrough,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.layers_outlined,
                        tooltip: 'Text Shadow',
                        isToggled: selectedElement?.hasShadow ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                hasShadow: !selectedElement.hasShadow,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.space_bar,
                        tooltip: 'Character Spacing',
                        isToggled: (selectedElement?.letterSpacing ?? 0.0) > 0,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                letterSpacing:
                                    selectedElement.letterSpacing == 0.0
                                    ? 3.0
                                    : 0.0,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.text_fields,
                        tooltip: 'Change Case',
                        onTap: isEnabled
                            ? () => _showCaseMenu(
                                context,
                                slideIndex,
                                selectedElement,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_color_text,
                        tooltip: 'Font Color',
                        onTap: isEnabled
                            ? () => _showColorPalette(
                                context,
                                slideIndex,
                                selectedElement,
                              )
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 4. Paragraph Group
            // ================================================================
            RibbonGroupBox(
              title: 'Paragraph',
              onDialogLauncherPressed: targetElement != null
                  ? () =>
                        _showParagraphDialog(context, slideIndex, targetElement)
                  : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _ribbonBtn(
                        icon: Icons.format_list_bulleted,
                        tooltip: 'Bullets',
                        isToggled: selectedElement?.isBullet ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isBullet: !selectedElement.isBullet,
                                isNumbered: false,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_list_numbered,
                        tooltip: 'Numbering',
                        isToggled: selectedElement?.isNumbered ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isNumbered: !selectedElement.isNumbered,
                                isBullet: false,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_indent_decrease,
                        tooltip: 'Decrease Indent',
                        onTap: isEnabled
                            ? () => presNotifier.updateElementBounds(
                                slideIndex,
                                selectedElement.id,
                                x: (selectedElement.x - 15).clamp(0, 750),
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_indent_increase,
                        tooltip: 'Increase Indent',
                        onTap: isEnabled
                            ? () => presNotifier.updateElementBounds(
                                slideIndex,
                                selectedElement.id,
                                x: (selectedElement.x + 15).clamp(0, 750),
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_line_spacing,
                        tooltip: 'Line Spacing',
                        onTap: isEnabled
                            ? () => _showLineSpacingMenu(
                                context,
                                slideIndex,
                                selectedElement,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.text_rotation_none,
                        tooltip: 'Text Direction',
                        isToggled: selectedElement?.isVerticalText ?? false,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                isVerticalText: !selectedElement.isVerticalText,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.vertical_align_center,
                        tooltip: 'Align Text',
                        onTap: targetElement != null
                            ? () => _showVerticalAlignMenu(
                                context,
                                slideIndex,
                                targetElement,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.bubble_chart_outlined,
                        tooltip: 'Convert to SmartArt Graphic',
                        onTap: () =>
                            _convertToSmartArt(slideIndex, targetElement),
                        alwaysEnabled: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _ribbonBtn(
                        icon: Icons.format_align_left,
                        tooltip: 'Align Text Left (Ctrl+L)',
                        isToggled: selectedElement?.alignment == TextAlign.left,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                alignment: TextAlign.left,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_align_center,
                        tooltip: 'Center (Ctrl+E)',
                        isToggled:
                            selectedElement?.alignment == TextAlign.center,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                alignment: TextAlign.center,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_align_right,
                        tooltip: 'Align Text Right (Ctrl+R)',
                        isToggled:
                            selectedElement?.alignment == TextAlign.right,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                alignment: TextAlign.right,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.format_align_justify,
                        tooltip: 'Justify (Ctrl+J)',
                        isToggled:
                            selectedElement?.alignment == TextAlign.justify,
                        onTap: isEnabled
                            ? () => presNotifier.updateElementFormatting(
                                slideIndex,
                                selectedElement.id,
                                alignment: TextAlign.justify,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        icon: Icons.view_column_outlined,
                        tooltip: 'Columns',
                        onTap: targetElement != null
                            ? () => _showColumnsMenu(
                                context,
                                slideIndex,
                                targetElement,
                              )
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 5. Drawing Group
            // ================================================================
            RibbonGroupBox(
              title: 'Drawing',
              onDialogLauncherPressed: targetElement != null
                  ? () => _showFormatShapeDialog(
                      context,
                      slideIndex,
                      targetElement,
                    )
                  : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Mini shapes grid (3 rows x 4 items) + up, down, more buttons
                  Row(
                    children: [
                      Container(
                        width: 140,
                        height: 78,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppColors.borderStrong),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 3,
                                mainAxisSpacing: 3,
                                childAspectRatio: 1.3,
                              ),
                          itemCount: 12,
                          itemBuilder: (context, idx) {
                            final shapeIdx =
                                (idx + _shapeGalleryRowOffset * 4) %
                                _miniGalleryShapes.length;
                            final shapeName = _miniGalleryShapes[shapeIdx];
                            return InkWell(
                              onTap: () => _onShapeClicked(shapeName),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFFC4CAD3),
                                    width: 0.8,
                                  ),
                                  borderRadius: BorderRadius.circular(1.5),
                                ),
                                child: ShapePainterWidget(
                                  shapeType: shapeName,
                                  color: const Color(0xFF4472C4)
                                      .withValues(alpha: 0.35),
                                  borderColor: const Color(0xFF2E5B9A),
                                  borderWidth: 1.0,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      // Up, Down, More arrows strip
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: () => setState(
                              () => _shapeGalleryRowOffset =
                                  (_shapeGalleryRowOffset - 1).clamp(0, 2),
                            ),
                            child: Container(
                              width: 16,
                              height: 26,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.borderStrong,
                                ),
                                color: const Color(0xFFF0F4F8),
                              ),
                              child: const Icon(Icons.arrow_drop_up, size: 14),
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(
                              () => _shapeGalleryRowOffset =
                                  (_shapeGalleryRowOffset + 1).clamp(0, 2),
                            ),
                            child: Container(
                              width: 16,
                              height: 26,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.borderStrong,
                                ),
                                color: const Color(0xFFF0F4F8),
                              ),
                              child: const Icon(
                                Icons.arrow_drop_down,
                                size: 14,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => _showFullShapesGallery(context),
                            child: Container(
                              width: 16,
                              height: 26,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.borderStrong,
                                ),
                                color: const Color(0xFFF0F4F8),
                              ),
                              child: const Icon(Icons.expand_more, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),

                  // Quick Styles (Large button with dropdown)
                  ExcludeFocus(
                    excluding: true,
                    child: RibbonLargeButton(
                      label: 'Quick\nStyles',
                      icon: Icons.auto_awesome,
                      hasDropdown: true,
                      isEnabled: targetElement != null,
                      onPressed: targetElement != null
                          ? () => _showQuickStylesGallery(
                              context,
                              slideIndex,
                              targetElement,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 4),

                  // Shape Fill, Shape Outline, Shape Effects
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ribbonBtn(
                        label: 'Shape Fill',
                        icon: Icons.format_color_fill,
                        tooltip: 'Shape Fill',
                        hasDropdown: true,
                        onTap: isEnabled
                            ? () => _showColorPalette(
                                context,
                                slideIndex,
                                selectedElement,
                                isFill: true,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Shape Outline',
                        icon: Icons.border_color,
                        tooltip: 'Shape Outline',
                        hasDropdown: true,
                        onTap: isEnabled
                            ? () => _showColorPalette(
                                context,
                                slideIndex,
                                selectedElement,
                                isFill: false,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Shape Effects',
                        icon: Icons.auto_fix_high,
                        tooltip: 'Shape Effects',
                        hasDropdown: true,
                        onTap: selectedElement == null
                            ? null
                            : () => _showShapeEffectsMenu(
                                context,
                                slideIndex,
                                selectedElement,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 6. Arrange Group — always visible, no dropdown below the ribbon
            // ================================================================
            RibbonGroupBox(
              title: 'Arrange',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ribbonBtn(
                        label: 'Front',
                        icon: Icons.flip_to_front,
                        tooltip: 'Bring to Front',
                        onTap: isEnabled
                            ? () => presNotifier.bringElementToFront(
                                slideIndex,
                                selectedElement.id,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Back',
                        icon: Icons.flip_to_back,
                        tooltip: 'Send to Back',
                        onTap: isEnabled
                            ? () => presNotifier.sendElementToBack(
                                slideIndex,
                                selectedElement.id,
                              )
                            : null,
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ribbonBtn(
                        label: 'Fwd',
                        icon: Icons.arrow_upward,
                        tooltip: 'Bring Forward',
                        onTap: isEnabled
                            ? () => presNotifier.bringElementForward(
                                slideIndex,
                                selectedElement.id,
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Bwd',
                        icon: Icons.arrow_downward,
                        tooltip: 'Send Backward',
                        onTap: isEnabled
                            ? () => presNotifier.sendElementBackward(
                                slideIndex,
                                selectedElement.id,
                              )
                            : null,
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ribbonBtn(
                        label: 'Left',
                        icon: Icons.align_horizontal_left,
                        tooltip: 'Align Left',
                        onTap: isEnabled
                            ? () => presNotifier.alignElement(
                                slideIndex,
                                selectedElement.id,
                                'left',
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Ctr',
                        icon: Icons.align_horizontal_center,
                        tooltip: 'Align Center',
                        onTap: isEnabled
                            ? () => presNotifier.alignElement(
                                slideIndex,
                                selectedElement.id,
                                'center',
                              )
                            : null,
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ribbonBtn(
                        label: 'Right',
                        icon: Icons.align_horizontal_right,
                        tooltip: 'Align Right',
                        onTap: isEnabled
                            ? () => presNotifier.alignElement(
                                slideIndex,
                                selectedElement.id,
                                'right',
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Rot',
                        icon: Icons.rotate_right,
                        tooltip: 'Rotate Right 90°',
                        onTap: isEnabled
                            ? () => presNotifier.rotateElement(
                                slideIndex,
                                selectedElement.id,
                                90.0,
                              )
                            : null,
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ribbonBtn(
                        label: (selectedElement?.groupId.isEmpty ?? true)
                            ? 'Group'
                            : 'Ungroup',
                        icon: (selectedElement?.groupId.isEmpty ?? true)
                            ? Icons.group_work
                            : Icons.call_split,
                        tooltip: (selectedElement?.groupId.isEmpty ?? true)
                            ? 'Group with overlapping objects'
                            : 'Ungroup',
                        onTap: isEnabled
                            ? () => presNotifier.groupElements(
                                slideIndex,
                                selectedElement.id,
                                selectedElement.groupId.isEmpty
                                    ? const Uuid().v4()
                                    : '',
                              )
                            : null,
                      ),
                      _ribbonBtn(
                        label: 'Pane',
                        icon: Icons.layers_outlined,
                        tooltip: 'Selection Pane',
                        onTap: () => editorNotifier.toggleSelectionPane(true),
                        alwaysEnabled: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 7. Editing Group
            // ================================================================
            RibbonGroupBox(
              title: 'Editing',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ribbonBtn(
                    label: 'Find',
                    icon: Icons.search,
                    tooltip: 'Find text (Ctrl+F)',
                    onTap: () => _openRealReplaceDialog(context),
                    alwaysEnabled: true,
                  ),
                  _ribbonBtn(
                    label: 'Replace',
                    icon: Icons.find_replace,
                    tooltip: 'Replace text (Ctrl+H)',
                    hasDropdown: true,
                    onTap: () => _showReplaceMenu(context),
                    alwaysEnabled: true,
                  ),
                  _ribbonBtn(
                    label: 'Select',
                    icon: Icons.touch_app,
                    tooltip: 'Select items',
                    hasDropdown: true,
                    onTap: () => _showSelectMenu(context, slideIndex),
                    alwaysEnabled: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 1),

            // ================================================================
            // 7. Library Group
            // ================================================================
            RibbonGroupBox(
              title: 'Library',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeFocus(
                    excluding: true,
                    child: RibbonLargeButton(
                      label: 'Templates',
                      icon: Icons.style_outlined,
                      onPressed: () => _openTemplates(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
