import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/icons/insert_icons.dart';
import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../core/widgets/ribbon_menu.dart';
import '../../../core/widgets/ribbon_small_button.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../canvas/slide_preview.dart';
import '../dialogs/shapes_picker.dart';
import '../dialogs/table_grid_picker.dart';
import '../dialogs/table_insert_sheet.dart';

class InsertTab extends ConsumerStatefulWidget {
  const InsertTab({super.key});

  @override
  ConsumerState<InsertTab> createState() => _InsertTabState();
}

class _InsertTabState extends ConsumerState<InsertTab> {
  static const _uuid = Uuid();
  final Set<String> _installedAddIns = <String>{};

  int get _slideIndex => ref.read(editorControllerProvider).currentSlideIndex;


  int get _slideCount =>
      ref.read(presentationControllerProvider).slides.length;
  String? get _selectedId {
    final e = ref.read(editorControllerProvider);
    return e.selectedElementId ?? e.lastSelectedElementId;
  }

  SlideElement? get _selectedElement {
    final id = _selectedId;
    if (id == null) return null;
    return ref
        .read(presentationControllerProvider.notifier)
        .getElement(_slideIndex, id);
  }

  SlideElement? get _selectedTextElement {
    final el = _selectedElement;
    if (el == null) return null;
    if (el.type == SlideElementType.text) return el;
    return null;
  }

  static const List<String> _fontFamilies = [
    'Calibri',
    'Arial',
    'Times New Roman',
    'Georgia',
    'Verdana',
    'Cambria',
    'Trebuchet MS',
    'Consolas',
  ];

  static const List<double> _fontSizes = [
    10, 11, 12, 14, 16, 18, 20, 24, 28, 32, 36, 44, 48, 60, 72,
  ];

  void _requireTextSelection() {
    _notify('Select a text box to apply formatting.');
  }

  void _updateSelectedFormatting({
    String? fontFamily,
    double? fontSize,
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    Color? fontColor,
    TextAlign? alignment,
    bool? isBullet,
    bool? isNumbered,
    double? lineSpacing,
  }) {
    final el = _selectedTextElement;
    if (el == null) {
      _requireTextSelection();
      return;
    }
    ref.read(presentationControllerProvider.notifier).updateElementFormatting(
          _slideIndex,
          el.id,
          fontFamily: fontFamily,
          fontSize: fontSize,
          isBold: isBold,
          isItalic: isItalic,
          isUnderline: isUnderline,
          fontColor: fontColor,
          alignment: alignment,
          isBullet: isBullet,
          isNumbered: isNumbered,
          lineSpacing: lineSpacing,
        );
  }

  void _changeIndent(int delta) {
    final el = _selectedTextElement;
    if (el == null) {
      _requireTextSelection();
      return;
    }
    ref.read(presentationControllerProvider.notifier).updateElementBounds(
          _slideIndex,
          el.id,
          x: (el.x + delta).clamp(0.0, 750.0),
        );
  }

  Future<void> _pickFontColor() async {
    final el = _selectedTextElement;
    if (el == null) {
      _requireTextSelection();
      return;
    }
    final colors = <Color>[
      Colors.black,
      const Color(0xFF444444),
      Colors.white,
      const Color(0xFFD32F2F),
      const Color(0xFFC62828),
      const Color(0xFFFF6F00),
      const Color(0xFFF9A825),
      const Color(0xFF2E7D32),
      const Color(0xFF1565C0),
      const Color(0xFF283593),
      const Color(0xFF6A1B9A),
      const Color(0xFF00838F),
      const Color(0xFF4E342E),
      const Color(0xFF546E7A),
    ];
    final selected = await showDialog<Color>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Font Color'),
        content: SizedBox(
          width: 280,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final color in colors)
                InkWell(
                  onTap: () => Navigator.pop(ctx, color),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color,
                      border: Border.all(color: Colors.black26),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selected == null) return;
    _updateSelectedFormatting(fontColor: selected);
  }

  void _insert(SlideElement el) {
    ref
        .read(presentationControllerProvider.notifier)
        .addElement(_slideIndex, el);
    ref.read(editorControllerProvider.notifier).selectElement(el.id);
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1200),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Slides
  // ---------------------------------------------------------------------------
  void _addSlide({SlideLayoutType layout = SlideLayoutType.titleAndContent}) {
    ref
        .read(presentationControllerProvider.notifier)
        .addSlide(layout: layout, insertAfterIndex: _slideIndex);
  }

  Future<void> _showSlidesMenu(BuildContext anchor) async {
    final layout = await showRibbonMenu<SlideLayoutType>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: SlideLayoutType.titleSlide,
          icon: Icons.title,
          label: 'Title Slide',
        ),
        ribbonMenuItem(
          value: SlideLayoutType.titleAndContent,
          icon: Icons.short_text,
          label: 'Title and Content',
        ),
        ribbonMenuItem(
          value: SlideLayoutType.blank,
          icon: Icons.crop_16_9_outlined,
          label: 'Blank',
        ),
      ],
    );
    if (layout != null) _addSlide(layout: layout);
  }

  /// Renders the current slide offscreen with the same [SlidePreview] used by
  /// slideshow/preview, captures it as PNG, and inserts that image. This is a
  /// real current-slide screenshot (not a screen grab of the whole desktop).
  Future<void> _insertScreenshot() async {
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) return;
    final index = _slideIndex.clamp(0, presentation.slides.length - 1);
    final slide = presentation.slides[index];
    final overlay = Overlay.of(context);
    final boundaryKey = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: 0,
        top: 0,
        child: IgnorePointer(
          child: Transform.scale(
            scale: 0.0001,
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: boundaryKey,
              child: SlidePreview(
                presentation: presentation,
                slide: slide,
                showPlaceholders: false,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final boundary =
          boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;

      final directory = await Directory.systemTemp.createTemp(
        'ispc_slide_capture',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}'
        'slide_${index + 1}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);

      _insert(
        SlideElement(
          id: _uuid.v4(),
          type: SlideElementType.image,
          x: 200,
          y: 150,
          width: 400,
          height: 300,
          imagePath: file.path,
        ),
      );
      _notify('Inserted the current slide as a picture.');
    } catch (_) {
      _notify('Could not capture the current slide.');
    } finally {
      entry.remove();
    }
  }

  void _addText({
    required String text,
    double x = 90,
    double y = 360,
    double w = 360,
    double h = 80,
    double size = 24,
    bool bold = false,
    Color? color,
    String linkUrl = '',
  }) {
    _insert(
      SlideElement(
        id: _uuid.v4(),
        type: SlideElementType.text,
        x: x,
        y: y,
        width: w,
        height: h,
        text: text,
        fontSize: size,
        isBold: bold,
        fontColor: color ?? const Color(0xFF111111),
        placeholderHint: text.isEmpty ? 'Click to add text' : '',
        linkUrl: linkUrl,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Table
  // ---------------------------------------------------------------------------
  void _insertTable(int rows, int columns) {
    _insert(
      SlideElement(
        id: _uuid.v4(),
        type: SlideElementType.table,
        x: 70,
        y: 300,
        width: (columns * 105.0).clamp(240.0, 680.0),
        height: (rows * 38.0).clamp(90.0, 480.0),
        fontSize: 16,
        alignment: TextAlign.left,
        tableStyle: 'medium',
        rows: rows,
        columns: columns,
        cellTexts: List.generate(rows, (_) => List<String>.filled(columns, '')),
        tableColumnWeights: List<double>.filled(columns, 1),
        tableRowWeights: List<double>.filled(rows, 1),
      ),
    );
    _notify('Table inserted. Tap a cell to type, or use Edit table.');
  }

  Future<void> _showTableGrid() async {
    if (useMobileLayout(context)) {
      final size = await showTableInsertSheet(context);
      if (size == null || !mounted) return;
      _insertTable(size.rows, size.columns);
      // The Insert tab lives inside the mobile command sheet; dismiss it so
      // the user lands back on the canvas with the new table visible.
      final route = ModalRoute.of(context);
      if (route is ModalBottomSheetRoute) {
        Navigator.of(context).pop();
      }
      return;
    }

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          Positioned(
            left: 4,
            top: 132,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(3),
              child: TableGridPicker(
                onSelect: (rows, cols) => _insertTable(rows, cols),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Pictures
  // ---------------------------------------------------------------------------
  Future<void> _pickImages({bool multiple = false}) async {
    if (!multiple) {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file?.path == null) return;
      _insert(
        SlideElement(
          id: _uuid.v4(),
          type: SlideElementType.image,
          x: 90,
          y: 340,
          width: 260,
          height: 195,
          imagePath: file!.path!,
        ),
      );
      return;
    }

    final files = await FilePicker.pickFiles(type: FileType.image);
    final valid = files.where((f) => f.path != null).toList();
    if (valid.isEmpty) return;
    for (int i = 0; i < valid.length; i++) {
      final double dx = 100 + (i % 2) * 220;
      final double dy = 100 + (i ~/ 2) * 170;
      _insert(
        SlideElement(
          id: _uuid.v4(),
          type: SlideElementType.image,
          x: dx,
          y: dy,
          width: 200,
          height: 150,
          imagePath: valid[i].path!,
        ),
      );
    }
  }

  void _showOnlinePicturesDialog() {
    final urlController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Online Pictures'),
        content: TextField(
          controller: urlController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Image URL',
            hintText: 'https://example.com/image.png',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final url = urlController.text.trim();
              Navigator.pop(ctx);
              if (url.isNotEmpty) {
                _insert(
                  SlideElement(
                    id: _uuid.v4(),
                    type: SlideElementType.image,
                    x: 150,
                    y: 340,
                    width: 320,
                    height: 240,
                    imagePath: url,
                  ),
                );
              }
            },
            child: const Text('Insert'),
          ),
        ],
      ),
    );
  }

  void _showScreenshotDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Screenshot'),
        content: const Text('Choose a screen image to insert into the slide.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _pickImages();
            },
            child: const Text('Choose Image'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Add-ins
  // ---------------------------------------------------------------------------
  void _showAddInsDialog({required bool mine}) {
    const available = [
      'Web Video Player',
      'QR Code Generator',
      'Dictionary',
      'Pexels Images',
      'Diagram Builder',
    ];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final list = mine ? _installedAddIns.toList() : available;
          return AlertDialog(
            title: Text(mine ? 'My Add-ins' : 'Office Add-ins'),
            content: SizedBox(
              width: 360,
              height: 260,
              child: list.isEmpty
                  ? const Center(child: Text('No add-ins installed yet.'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final name = list[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.extension_outlined,
                            size: 20,
                          ),
                          title: Text(name),
                          trailing: TextButton(
                            onPressed: () {
                              setDialogState(() {
                                if (mine) {
                                  _installedAddIns.remove(name);
                                } else {
                                  _installedAddIns.add(name);
                                }
                              });
                            },
                            child: Text(mine ? 'Remove' : 'Add'),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Media
  // ---------------------------------------------------------------------------
  Future<void> _pickMedia({required bool audio}) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: audio
          ? ['mp3', 'wav', 'm4a', 'aac', 'ogg']
          : ['mp4', 'mov', 'avi', 'mkv', 'wmv', 'webm'],
    );
    if (file?.path == null) return;
    _insert(
      SlideElement(
        id: _uuid.v4(),
        type: audio ? SlideElementType.audio : SlideElementType.video,
        x: 260,
        y: 220,
        width: 280,
        height: 160,
        mediaPath: file!.path!,
        text: audio ? 'Audio' : 'Video',
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Links / Actions
  // ---------------------------------------------------------------------------
  String _normalizeLinkUrl(String input) {
    var url = input.trim();
    if (url.isEmpty) return '';
    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(url);
    if (!hasScheme) {
      // Treat plain domains/emails/paths sensibly.
      if (url.contains('@') && !url.contains(' ')) {
        url = 'mailto:$url';
      } else {
        url = 'https://$url';
      }
    }
    return url;
  }

  bool _isValidLinkUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    if (uri.scheme == 'mailto') {
      return uri.path.contains('@');
    }
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      return (uri.host).isNotEmpty;
    }
    // Allow other schemes (tel:, etc.) if they have content.
    return uri.scheme.isNotEmpty && (uri.path.isNotEmpty || uri.host.isNotEmpty);
  }

  void _showLinkDialog() {
    final selected = _selectedId;
    final existing = selected == null
        ? null
        : ref
            .read(presentationControllerProvider.notifier)
            .getElement(_slideIndex, selected);
    final controller = TextEditingController(text: existing?.linkUrl ?? '');
    String? errorText;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing?.linkUrl.isNotEmpty == true
              ? 'Edit Hyperlink'
              : 'Insert Hyperlink'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Address',
              hintText: 'https://example.com',
              errorText: errorText,
            ),
            onChanged: (_) {
              if (errorText != null) {
                setDialogState(() => errorText = null);
              }
            },
          ),
          actions: [
            if (existing?.linkUrl.isNotEmpty == true)
              TextButton(
                onPressed: () {
                  ref
                      .read(presentationControllerProvider.notifier)
                      .updateElementLink(_slideIndex, selected!, '');
                  Navigator.pop(ctx);
                  _notify('Hyperlink removed.');
                },
                child: const Text('Remove Link'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final raw = controller.text.trim();
                if (raw.isEmpty) {
                  setDialogState(
                    () => errorText = 'Enter a web address or email.',
                  );
                  return;
                }
                final url = _normalizeLinkUrl(raw);
                if (!_isValidLinkUrl(url)) {
                  setDialogState(
                    () => errorText = 'Enter a valid URL (for example https://example.com).',
                  );
                  return;
                }
                Navigator.pop(ctx);
                if (selected != null) {
                  ref
                      .read(presentationControllerProvider.notifier)
                      .updateElementLink(_slideIndex, selected, url);
                  _notify('Hyperlink applied.');
                } else {
                  _addText(
                    text: url,
                    size: 18,
                    color: const Color(0xFF1F4E79),
                    linkUrl: url,
                  );
                  _notify('Inserted a linked text box. Tap it in Slide Show.');
                }
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  void _showActionDialog() {
    final selected = _selectedId;
    if (selected == null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Action'),
          content: const Text(
            'Select an object on the slide first, then choose an action.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    final current = ref
        .read(presentationControllerProvider.notifier)
        .getElement(_slideIndex, selected);
    final existing = current?.actionType ?? '';
    String actionKind = 'next';
    int slideTarget = _slideIndex.clamp(0, _slideCount - 1);
    final urlController = TextEditingController();

    if (existing.startsWith('slide:')) {
      actionKind = 'slide';
      slideTarget =
          int.tryParse(existing.substring('slide:'.length)) ?? slideTarget;
    } else if (existing.startsWith('url:')) {
      actionKind = 'url';
      urlController.text = existing.substring('url:'.length);
    } else if (existing == 'previous' ||
        existing == 'first' ||
        existing == 'last' ||
        existing == 'end' ||
        existing == 'none' ||
        existing == 'next') {
      actionKind = existing;
    } else if (existing.isNotEmpty) {
      actionKind = 'next';
    }

    String? errorText;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Action Settings'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: actionKind,
                  decoration: const InputDecoration(labelText: 'On click'),
                  items: const [
                    DropdownMenuItem(
                      value: 'next',
                      child: Text('Next Slide'),
                    ),
                    DropdownMenuItem(
                      value: 'previous',
                      child: Text('Previous Slide'),
                    ),
                    DropdownMenuItem(
                      value: 'first',
                      child: Text('First Slide'),
                    ),
                    DropdownMenuItem(
                      value: 'last',
                      child: Text('Last Slide'),
                    ),
                    DropdownMenuItem(
                      value: 'slide',
                      child: Text('Hyperlink to Slide...'),
                    ),
                    DropdownMenuItem(
                      value: 'url',
                      child: Text('Hyperlink to URL...'),
                    ),
                    DropdownMenuItem(value: 'end', child: Text('End Show')),
                    DropdownMenuItem(value: 'none', child: Text('None')),
                  ],
                  onChanged: (v) => setDialogState(() {
                    actionKind = v ?? 'next';
                    errorText = null;
                  }),
                ),
                if (actionKind == 'slide') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: slideTarget.clamp(0, _slideCount - 1),
                    decoration: const InputDecoration(labelText: 'Slide'),
                    items: List.generate(
                      _slideCount,
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text('Slide ${i + 1}'),
                      ),
                    ),
                    onChanged: (v) =>
                        setDialogState(() => slideTarget = v ?? 0),
                  ),
                ],
                if (actionKind == 'url') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlController,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: 'URL',
                      hintText: 'https://example.com',
                      errorText: errorText,
                    ),
                    onChanged: (_) {
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                  ),
                ],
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
                String value = actionKind;
                if (actionKind == 'slide') {
                  value = 'slide:${slideTarget.clamp(0, _slideCount - 1)}';
                } else if (actionKind == 'url') {
                  final raw = urlController.text.trim();
                  if (raw.isEmpty) {
                    setDialogState(() => errorText = 'Enter a URL.');
                    return;
                  }
                  final normalized = _normalizeLinkUrl(raw);
                  if (!_isValidLinkUrl(normalized)) {
                    setDialogState(() =>
                        errorText = 'Enter a valid URL (for example https://example.com).');
                    return;
                  }
                  value = 'url:$normalized';
                }
                ref
                    .read(presentationControllerProvider.notifier)
                    .updateElementAction(_slideIndex, selected, value);
                Navigator.pop(ctx);
                _notify(actionKind == 'none'
                    ? 'Action removed.'
                    : 'Action applied.');
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Comments
  // ---------------------------------------------------------------------------
  void _showCommentDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Comment'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Write a comment...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx);
              if (text.isEmpty) return;
              final pres = ref.read(presentationControllerProvider);
              final notes = pres.slides[_slideIndex].notes;
              ref
                  .read(presentationControllerProvider.notifier)
                  .updateSlideNotes(
                    _slideIndex,
                    '$notes\n[Comment] $text'.trim(),
                  );
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Text tools
  // ---------------------------------------------------------------------------
  void _showHeaderFooterDialog() {
    final headerController = TextEditingController();
    final footerController = TextEditingController();
    bool applyAll = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Header and Footer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: headerController,
                decoration: const InputDecoration(labelText: 'Header'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: footerController,
                decoration: const InputDecoration(labelText: 'Footer'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: applyAll,
                title: const Text('Apply to all slides'),
                onChanged: (v) => setDialogState(() => applyAll = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final header = headerController.text.trim();
                final footer = footerController.text.trim();
                Navigator.pop(ctx);
                final count = ref
                    .read(presentationControllerProvider)
                    .slides
                    .length;
                final last = applyAll ? count : _slideIndex + 1;
                for (int i = applyAll ? 0 : _slideIndex; i < last; i++) {
                  if (header.isNotEmpty) {
                    ref
                        .read(presentationControllerProvider.notifier)
                        .addElement(
                          i,
                          SlideElement(
                            id: _uuid.v4(),
                            type: SlideElementType.text,
                            x: 20,
                            y: 8,
                            width: 760,
                            height: 30,
                            text: header,
                            fontSize: 12,
                            fontColor: const Color(0xFF666666),
                          ),
                        );
                  }
                  if (footer.isNotEmpty) {
                    ref
                        .read(presentationControllerProvider.notifier)
                        .addElement(
                          i,
                          SlideElement(
                            id: _uuid.v4(),
                            type: SlideElementType.text,
                            x: 20,
                            y: 565,
                            width: 760,
                            height: 30,
                            text: footer,
                            fontSize: 12,
                            fontColor: const Color(0xFF666666),
                          ),
                        );
                  }
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  void _showWordArtDialog() {
    final controller = TextEditingController(text: 'WordArt');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('WordArt'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Text'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.isEmpty
                  ? 'WordArt'
                  : controller.text;
              Navigator.pop(ctx);
              _addText(
                text: text,
                x: 120,
                y: 350,
                w: 400,
                h: 110,
                size: 44,
                bold: true,
                color: const Color(0xFFD24726),
              );
            },
            child: const Text('Insert'),
          ),
        ],
      ),
    );
  }

  void _showDateTimeDialog() {
    final now = DateTime.now();
    final options = [
      '${now.day}/${now.month}/${now.year}',
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      '${now.day}/${now.month}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
    ];
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Date and Time'),
        children: options
            .map(
              (o) => SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(ctx);
                  _addText(text: o, x: 250, y: 500, w: 300, h: 40, size: 16);
                },
                child: Text(o),
              ),
            )
            .toList(),
      ),
    );
  }

  void _showSlideNumberDialog() {
    final count = ref.read(presentationControllerProvider).slides.length;
    for (int i = 0; i < count; i++) {
      ref
          .read(presentationControllerProvider.notifier)
          .addElement(
            i,
            SlideElement(
              id: _uuid.v4(),
              type: SlideElementType.text,
              x: 720,
              y: 565,
              width: 60,
              height: 28,
              text: '${i + 1}',
              fontSize: 12,
              alignment: TextAlign.right,
              fontColor: const Color(0xFF666666),
            ),
          );
    }
  }

  void _showObjectDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Insert Object'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Object content',
            hintText: 'Type or paste object content',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _addText(text: text, x: 150, y: 360, w: 400, h: 150, size: 16);
              }
            },
            child: const Text('Insert'),
          ),
        ],
      ),
    );
  }

  void _showEquationDialog() {
    final controller = TextEditingController(text: 'E = mcÂ²');
    const presets = [
      'E = mcÂ²',
      'aÂ² + bÂ² = cÂ²',
      'âˆ‘ xáµ¢',
      'âˆ« f(x) dx',
      'âˆšx',
      'Ï€rÂ²',
    ];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Equation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: presets
                  .map(
                    (p) => ActionChip(
                      label: Text(p),
                      onPressed: () => controller.text = p,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Equation'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _addText(
                  text: text,
                  x: 200,
                  y: 380,
                  w: 360,
                  h: 90,
                  size: 30,
                  color: const Color(0xFF1F4E79),
                );
              }
            },
            child: const Text('Insert'),
          ),
        ],
      ),
    );
  }

  void _showSymbolDialog() {
    const symbols = [
      'Â©',
      'Â®',
      'â„¢',
      'â‚¬',
      'Â£',
      'Â¥',
      'Â±',
      'Ã—',
      'Ã·',
      'â‰¤',
      'â‰¥',
      'â‰ ',
      'âˆž',
      'Âµ',
      'Â°',
      'â†’',
      'â†',
      'â†‘',
      'â†“',
      'âœ“',
      'â˜…',
      'â™¥',
      'Î±',
      'Î²',
      'Î³',
      'Ï€',
      'Î©',
      'âˆ‘',
    ];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Symbol'),
        content: SizedBox(
          width: 320,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: symbols
                .map(
                  (s) => InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _addText(
                        text: s,
                        x: 300,
                        y: 380,
                        w: 120,
                        h: 90,
                        size: 44,
                      );
                    },
                    child: Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(s, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Zoom
  // ---------------------------------------------------------------------------
  void _insertZoom(String label, {int target = -1}) {
    _insert(
      SlideElement(
        id: _uuid.v4(),
        type: SlideElementType.zoom,
        x: 180,
        y: 380,
        width: 260,
        height: 160,
        text: label,
        zoomTargetSlide: target,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Illustrations: Shapes / Icons / 3D Models / SmartArt / Chart
  // ---------------------------------------------------------------------------
  void _showShapePicker() {
    showDialog(
      context: context,
      barrierColor: const Color(0x22000000),
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        child: ShapesPicker(
          onShapeSelected: (name) {
            _insert(
              SlideElement(
                id: _uuid.v4(),
                type: SlideElementType.shape,
                x: 140,
                y: 350,
                width: 240,
                height: 140,
                text: name,
              ),
            );
          },
        ),
      ),
    );
  }

  void _showIconPicker() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Icons'),
        content: SizedBox(
          width: 360,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: insertIcons.length,
            itemBuilder: (_, i) {
              final entry = insertIcons.entries.elementAt(i);
              return Tooltip(
                message: entry.key,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    _insert(
                      SlideElement(
                        id: _uuid.v4(),
                        type: SlideElementType.icon,
                        x: 300,
                        y: 380,
                        width: 120,
                        height: 90,
                        text: entry.key,
                        iconName: entry.key,
                        fontColor: const Color(0xFF2F75B5),
                      ),
                    );
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FAFD),
                      border: Border.all(color: const Color(0xFFD7E3F0)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Icon(
                      entry.value,
                      size: 24,
                      color: const Color(0xFF2F75B5),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickModel() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['glb', 'gltf', 'obj', 'fbx', 'stl'],
    );
    if (file?.path == null) return;
    _insert(
      SlideElement(
        id: _uuid.v4(),
        type: SlideElementType.model3d,
        x: 220,
        y: 330,
        width: 260,
        height: 180,
        mediaPath: file!.path!,
        text: file.name,
      ),
    );
  }

  void _showSmartArtPicker() {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Choose a SmartArt Graphic'),
        children: ['Process', 'Cycle', 'Hierarchy']
            .map(
              (kind) => SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(ctx);
                  final id = _uuid.v4();
                  final steps = switch (kind) {
                    'Cycle' => ['Plan', 'Do', 'Check'],
                    'Hierarchy' => ['Top', 'Left', 'Right'],
                    _ => ['Start', 'Process', 'Finish'],
                  };
                  _insert(
                    SlideElement(
                      id: id,
                      type: SlideElementType.smartart,
                      x: 90,
                      y: 350,
                      width: 480,
                      height: 150,
                      text: kind,
                      smartArtSteps: steps,
                    ),
                  );
                  _editSmartArtSteps(id, steps);
                },
                child: Text(kind),
              ),
            )
            .toList(),
      ),
    );
  }

  void _editSmartArtSteps(String elementId, List<String> steps) {
    final controllers = steps
        .map((s) => TextEditingController(text: s))
        .toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit SmartArt text'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < controllers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: controllers[i],
                    decoration: InputDecoration(
                      labelText: 'Step ${i + 1}',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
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
              ref
                  .read(presentationControllerProvider.notifier)
                  .updateElementData(
                    _slideIndex,
                    elementId,
                    smartArtSteps: controllers
                        .map((c) => c.text.trim())
                        .toList(),
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showChartPicker() {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Insert Chart'),
        children: ['Column', 'Bar', 'Pie', 'Line']
            .map(
              (kind) => SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(ctx);
                  final id = _uuid.v4();
                  const labels = ['Category 1', 'Category 2', 'Category 3', 'Category 4'];
                  const values = [4.3, 2.5, 3.5, 4.5];
                  _insert(
                    SlideElement(
                      id: id,
                      type: SlideElementType.chart,
                      x: 120,
                      y: 140,
                      width: 420,
                      height: 280,
                      text: '$kind Chart',
                      // Store chart kind in iconName for stable rendering/title edits.
                      iconName: kind.toLowerCase(),
                      chartLabels: labels,
                      chartValues: values,
                    ),
                  );
                  _editChartData(
                    id,
                    labels,
                    values,
                    title: '$kind Chart',
                    kind: kind,
                  );
                },
                child: Row(
                  children: [
                    Icon(
                      kind == 'Pie'
                          ? Icons.pie_chart
                          : kind == 'Line'
                          ? Icons.show_chart
                          : kind == 'Bar'
                          ? Icons.bar_chart
                          : Icons.insert_chart_outlined,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text('$kind Chart'),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  void _editChartData(
    String elementId,
    List<String> labels,
    List<double> values, {
    String? title,
    String? kind,
  }) {
    final titleController = TextEditingController(text: title ?? 'Chart');
    final labelControllers = labels
        .map((s) => TextEditingController(text: s))
        .toList();
    final valueControllers = values
        .map((v) => TextEditingController(text: v.toStringAsFixed(v % 1 == 0 ? 0 : 1)))
        .toList();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit chart data'),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.55,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Chart title',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Category',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      SizedBox(width: 12),
                      SizedBox(
                        width: 90,
                        child: Text(
                          'Value',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  for (int i = 0; i < labelControllers.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: labelControllers[i],
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 90,
                            child: TextField(
                              controller: valueControllers[i],
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                                signed: true,
                              ),
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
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
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = valueControllers
                  .map((c) => double.tryParse(c.text.trim()) ?? 0.0)
                  .toList();
              ref
                  .read(presentationControllerProvider.notifier)
                  .updateElementData(
                    _slideIndex,
                    elementId,
                    text: titleController.text.trim().isEmpty
                        ? (title ?? 'Chart')
                        : titleController.text.trim(),
                    chartLabels: labelControllers
                        .map((c) => c.text.trim())
                        .toList(),
                    chartValues: parsed,
                  );
              // Kind is preserved via iconName on the existing element.
              if (kind != null) {
                ref
                    .read(presentationControllerProvider.notifier)
                    .updateElementData(
                      _slideIndex,
                      elementId,
                      iconName: kind.toLowerCase(),
                    );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showScreenRecordingDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Screen Recording'),
        content: const Text(
          'Record your screen, then choose the recorded video to insert it on the slide.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _pickMedia(audio: false);
            },
            child: const Text('Choose Video'),
          ),
        ],
      ),
    );
  }

  void _showSlideZoomDialog() {
    final slides = ref.read(presentationControllerProvider).slides;
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Insert Slide Zoom'),
        children: List.generate(slides.length, (i) {
          return SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              _insertZoom('Slide ${i + 1}', target: i);
            },
            child: Text('Slide ${i + 1}'),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Compact chevron menus
  // ---------------------------------------------------------------------------
  Future<void> _showPicturesMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'device',
          label: 'This Device...',
          icon: Icons.image_outlined,
        ),
        ribbonMenuItem(
          value: 'online',
          label: 'Online Pictures...',
          icon: Icons.cloud_outlined,
        ),
        ribbonMenuItem(
          value: 'screenshot',
          label: 'Screenshot...',
          icon: Icons.screenshot_monitor_outlined,
        ),
        ribbonMenuItem(
          value: 'album',
          label: 'Photo Album...',
          icon: Icons.photo_album_outlined,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'device':
        await _pickImages();
      case 'album':
        await _pickImages(multiple: true);
      case 'online':
        _showOnlinePicturesDialog();
      case 'screenshot':
        _showScreenshotDialog();
    }
  }

  Future<void> _showVideoMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'device',
          label: 'Video on My PC...',
          icon: Icons.videocam_outlined,
        ),
        ribbonMenuItem(
          value: 'screen',
          label: 'Screen Recording...',
          icon: Icons.screen_share_outlined,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice == 'screen') {
      _showScreenRecordingDialog();
    } else {
      await _pickMedia(audio: false);
    }
  }

  Future<void> _showAddInsMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'get',
          label: 'Get Add-ins...',
          icon: Icons.add_box_outlined,
        ),
        ribbonMenuItem(
          value: 'mine',
          label: 'My Add-ins...',
          icon: Icons.extension_outlined,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    _showAddInsDialog(mine: choice == 'mine');
  }

  Future<void> _showZoomMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'slide',
          label: 'Slide Zoom...',
          icon: Icons.zoom_in_outlined,
        ),
        ribbonMenuItem(
          value: 'section',
          label: 'Section Zoom',
          icon: Icons.zoom_in_map_outlined,
        ),
        ribbonMenuItem(
          value: 'summary',
          label: 'Summary Zoom',
          icon: Icons.grid_view_outlined,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'slide':
        _showSlideZoomDialog();
      case 'section':
        _insertZoom('Section Zoom');
      case 'summary':
        _insertZoom('Summary Zoom');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = useMobileLayout(context);
    final textEl = _selectedTextElement;
    final canFormat = textEl != null;
    final selectedFont = (textEl != null && _fontFamilies.contains(textEl.fontFamily))
        ? textEl.fontFamily
        : 'Calibri';
    final selectedSize = (textEl != null && _fontSizes.contains(textEl.fontSize))
        ? textEl.fontSize
        : (textEl?.fontSize ?? 24.0);
    final currentAlign = textEl?.alignment ?? TextAlign.left;
    final currentLineSpacing = textEl?.lineSpacing ?? 1.2;

    Widget iconToggle({
      required IconData icon,
      required String tooltip,
      required bool toggled,
      required VoidCallback? onPressed,
    }) {
      return Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            width: 34,
            height: 30,
            decoration: BoxDecoration(
              color: toggled ? const Color(0xFFDCEAF7) : null,
              borderRadius: BorderRadius.circular(4),
              border: toggled
                  ? Border.all(color: const Color(0xFF8FB4DB))
                  : null,
            ),
            child: Icon(
              icon,
              size: 18,
              color: onPressed == null ? Colors.black26 : AppColors.text,
            ),
          ),
        ),
      );
    }

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
            // 1. Slides Group
            RibbonGroupBox(
              title: 'Slides',
              child: RibbonLargeButton(
                label: 'New Slide',
                icon: Icons.note_add_outlined,
                hasDropdown: true,
                width: 64,
                onPressed: _addSlide,
                onDropdownPressed: _showSlidesMenu,
              ),
            ),

            // 2. Tables Group
            RibbonGroupBox(
              title: 'Tables',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Table',
                    icon: Icons.grid_on_outlined,
                    hasDropdown: true,
                    onPressed: _showTableGrid,
                  ),
                ],
              ),
            ),

            // 2. Illustrations Group
            RibbonGroupBox(
              title: 'Illustrations',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Pictures',
                    icon: Icons.image_outlined,
                    hasDropdown: true,
                    width: 68,
                    onPressed: () => _pickImages(),
                    onDropdownPressed: _showPicturesMenu,
                  ),
                  RibbonLargeButton(
                    label: 'Screenshot',
                    icon: Icons.screenshot_monitor_outlined,
                    width: 70,
                    onPressed: _insertScreenshot,
                  ),
                  RibbonLargeButton(
                    label: 'Shapes',
                    icon: Icons.format_shapes,
                    hasDropdown: true,
                    width: 68,
                    onPressed: _showShapePicker,
                  ),
                  RibbonLargeButton(
                    label: 'Icons',
                    icon: Icons.emoji_symbols_outlined,
                    onPressed: _showIconPicker,
                  ),
                  RibbonLargeButton(
                    label: '3D Models',
                    icon: Icons.view_in_ar_outlined,
                    hasDropdown: true,
                    width: 68,
                    onPressed: _pickModel,
                  ),
                  RibbonLargeButton(
                    label: 'SmartArt',
                    icon: Icons.account_tree_outlined,
                    onPressed: _showSmartArtPicker,
                  ),
                  RibbonLargeButton(
                    label: 'Chart',
                    icon: Icons.insert_chart_outlined,
                    onPressed: _showChartPicker,
                  ),
                ],
              ),
            ),

            // 3. Add-ins Group
            RibbonGroupBox(
              title: 'Add-ins',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Add-ins',
                    icon: Icons.extension_outlined,
                    hasDropdown: true,
                    width: 68,
                    onPressed: () => _showAddInsDialog(mine: false),
                    onDropdownPressed: _showAddInsMenu,
                  ),
                ],
              ),
            ),

            // 4. Media Group
            RibbonGroupBox(
              title: 'Media',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Audio',
                    icon: Icons.audiotrack_outlined,
                    hasDropdown: true,
                    onPressed: () => _pickMedia(audio: true),
                  ),
                  RibbonLargeButton(
                    label: 'Video',
                    icon: Icons.videocam_outlined,
                    hasDropdown: true,
                    onPressed: () => _pickMedia(audio: false),
                    onDropdownPressed: _showVideoMenu,
                  ),
                ],
              ),
            ),

            // 5. Links Group
            RibbonGroupBox(
              title: 'Links',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Link',
                    icon: Icons.link_outlined,
                    hasDropdown: true,
                    onPressed: _showLinkDialog,
                  ),
                  RibbonLargeButton(
                    label: 'Action',
                    icon: Icons.touch_app_outlined,
                    onPressed: _showActionDialog,
                  ),
                ],
              ),
            ),

            // 6. Comments Group
            RibbonGroupBox(
              title: 'Comments',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Comment',
                    icon: Icons.comment_outlined,
                    onPressed: _showCommentDialog,
                  ),
                ],
              ),
            ),

            // 7. Text Group
            RibbonGroupBox(
              title: 'Text',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Text Box',
                    icon: Icons.text_fields_outlined,
                    onPressed: () => _addText(text: ''),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RibbonSmallButton(
                        label: 'Header & Footer',
                        icon: Icons.article_outlined,
                        onPressed: _showHeaderFooterDialog,
                      ),
                      RibbonSmallButton(
                        label: 'WordArt',
                        icon: Icons.format_paint_outlined,
                        hasDropdown: true,
                        onPressed: _showWordArtDialog,
                      ),
                      RibbonSmallButton(
                        label: 'Date & Time',
                        icon: Icons.calendar_today_outlined,
                        onPressed: _showDateTimeDialog,
                      ),
                    ],
                  ),
                  const SizedBox(width: 2),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RibbonSmallButton(
                        label: 'Slide Number',
                        icon: Icons.format_list_numbered_outlined,
                        onPressed: _showSlideNumberDialog,
                      ),
                      RibbonSmallButton(
                        label: 'Object',
                        icon: Icons.widgets_outlined,
                        onPressed: _showObjectDialog,
                      ),
                      RibbonSmallButton(
                        label: 'Signature Line',
                        icon: Icons.draw_outlined,
                        onPressed: () => _addText(
                          text: 'Signature: ___________________',
                          x: 120,
                          y: 450,
                          w: 420,
                          h: 50,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Font (real formatting; applies to selected text box)
            RibbonGroupBox(
              title: 'Font',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 150,
                          height: 30,
                          child: DropdownButtonFormField<String>(
                            value: selectedFont,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              border: OutlineInputBorder(),
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.text,
                              fontFamily: 'Segoe UI',
                            ),
                            items: [
                              for (final f in _fontFamilies)
                                DropdownMenuItem(
                                  value: f,
                                  child: Text(
                                    f,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontFamily: f, fontSize: 12),
                                  ),
                                ),
                            ],
                            onChanged: canFormat
                                ? (v) {
                                    if (v != null) {
                                      _updateSelectedFormatting(fontFamily: v);
                                    }
                                  }
                                : null,
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 72,
                          height: 30,
                          child: DropdownButtonFormField<double>(
                            value: _fontSizes.contains(selectedSize)
                                ? selectedSize
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              border: OutlineInputBorder(),
                            ),
                            hint: Text(
                              selectedSize.round().toString(),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.text,
                              fontFamily: 'Segoe UI',
                            ),
                            items: [
                              for (final s in _fontSizes)
                                DropdownMenuItem(
                                  value: s,
                                  child: Text(s.round().toString()),
                                ),
                            ],
                            onChanged: canFormat
                                ? (v) {
                                    if (v != null) {
                                      _updateSelectedFormatting(fontSize: v);
                                    }
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        iconToggle(
                          icon: Icons.format_bold,
                          tooltip: 'Bold',
                          toggled: textEl?.isBold ?? false,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    isBold: !textEl.isBold,
                                  )
                              : null,
                        ),
                        iconToggle(
                          icon: Icons.format_italic,
                          tooltip: 'Italic',
                          toggled: textEl?.isItalic ?? false,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    isItalic: !textEl.isItalic,
                                  )
                              : null,
                        ),
                        iconToggle(
                          icon: Icons.format_underlined,
                          tooltip: 'Underline',
                          toggled: textEl?.isUnderline ?? false,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    isUnderline: !textEl.isUnderline,
                                  )
                              : null,
                        ),
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Font Color',
                          child: InkWell(
                            onTap: canFormat ? _pickFontColor : _requireTextSelection,
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              width: 34,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: const Color(0xFFD0D0D0)),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.format_color_text,
                                    size: 16,
                                    color: canFormat ? AppColors.text : Colors.black26,
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    width: 16,
                                    height: 3,
                                    color: textEl?.fontColor ?? Colors.black,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Paragraph (real formatting; applies to selected text box)
            RibbonGroupBox(
              title: 'Paragraph',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        iconToggle(
                          icon: Icons.format_list_bulleted,
                          tooltip: 'Bullets',
                          toggled: textEl?.isBullet ?? false,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    isBullet: !textEl.isBullet,
                                    isNumbered: false,
                                  )
                              : null,
                        ),
                        iconToggle(
                          icon: Icons.format_list_numbered,
                          tooltip: 'Numbering',
                          toggled: textEl?.isNumbered ?? false,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    isNumbered: !textEl.isNumbered,
                                    isBullet: false,
                                  )
                              : null,
                        ),
                        const SizedBox(width: 6),
                        iconToggle(
                          icon: Icons.format_indent_decrease,
                          tooltip: 'Decrease indent',
                          toggled: false,
                          onPressed: canFormat ? () => _changeIndent(-15) : null,
                        ),
                        iconToggle(
                          icon: Icons.format_indent_increase,
                          tooltip: 'Increase indent',
                          toggled: false,
                          onPressed: canFormat ? () => _changeIndent(15) : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        iconToggle(
                          icon: Icons.format_align_left,
                          tooltip: 'Align left',
                          toggled: currentAlign == TextAlign.left,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    alignment: TextAlign.left,
                                  )
                              : null,
                        ),
                        iconToggle(
                          icon: Icons.format_align_center,
                          tooltip: 'Center',
                          toggled: currentAlign == TextAlign.center,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    alignment: TextAlign.center,
                                  )
                              : null,
                        ),
                        iconToggle(
                          icon: Icons.format_align_right,
                          tooltip: 'Align right',
                          toggled: currentAlign == TextAlign.right,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    alignment: TextAlign.right,
                                  )
                              : null,
                        ),
                        iconToggle(
                          icon: Icons.format_align_justify,
                          tooltip: 'Justify',
                          toggled: currentAlign == TextAlign.justify,
                          onPressed: canFormat
                              ? () => _updateSelectedFormatting(
                                    alignment: TextAlign.justify,
                                  )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 108,
                          height: 30,
                          child: DropdownButtonFormField<double>(
                            value: const [1.0, 1.15, 1.2, 1.5, 2.0, 2.5, 3.0]
                                    .contains(currentLineSpacing)
                                ? currentLineSpacing
                                : 1.2,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              border: OutlineInputBorder(),
                              labelText: 'Line',
                              labelStyle: TextStyle(fontSize: 10),
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.text,
                              fontFamily: 'Segoe UI',
                            ),
                            items: const [
                              DropdownMenuItem(value: 1.0, child: Text('1.0')),
                              DropdownMenuItem(value: 1.15, child: Text('1.15')),
                              DropdownMenuItem(value: 1.2, child: Text('1.2')),
                              DropdownMenuItem(value: 1.5, child: Text('1.5')),
                              DropdownMenuItem(value: 2.0, child: Text('2.0')),
                              DropdownMenuItem(value: 2.5, child: Text('2.5')),
                              DropdownMenuItem(value: 3.0, child: Text('3.0')),
                            ],
                            onChanged: canFormat
                                ? (v) {
                                    if (v != null) {
                                      _updateSelectedFormatting(lineSpacing: v);
                                    }
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // 8. Symbols Group
            RibbonGroupBox(
              title: 'Symbols',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Equation',
                    icon: Icons.functions_outlined,
                    hasDropdown: true,
                    width: 72,
                    onPressed: _showEquationDialog,
                  ),
                  RibbonLargeButton(
                    label: 'Symbol',
                    icon: Icons.abc_outlined,
                    onPressed: _showSymbolDialog,
                  ),
                ],
              ),
            ),

            // 9. Zoom Group
            RibbonGroupBox(
              title: 'Zoom',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RibbonLargeButton(
                    label: 'Zoom',
                    icon: Icons.zoom_in_map_outlined,
                    hasDropdown: true,
                    onPressed: _showSlideZoomDialog,
                    onDropdownPressed: _showZoomMenu,
                  ),
                ],
              ),
            ),
          ],
        );

    if (isMobile) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: row,
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        height: 128,
        child: row,
      ),
    );
  }
}

