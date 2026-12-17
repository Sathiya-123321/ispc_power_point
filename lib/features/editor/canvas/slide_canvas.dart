import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../../core/icons/insert_icons.dart';
import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/editor_controller.dart';
import '../../../state/ink_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../../state/ribbon_controller.dart';
import '../../../state/settings_controller.dart';
import '../../../state/thesaurus_controller.dart';
import '../dialogs/table_editor_sheet.dart';
import 'ink_overlay.dart';
import 'shape_painter.dart';
import 'table_widgets.dart';

class SlideCanvas extends ConsumerWidget {
  const SlideCanvas({super.key});

  void _showSlideContextMenu(
    BuildContext context,
    Offset globalPos,
    WidgetRef ref,
    int slideIndex,
  ) {
    // Capture messenger before async
    final messenger = ScaffoldMessenger.of(context);
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPos.dx,
        globalPos.dy,
        globalPos.dx + 1,
        globalPos.dy + 1,
      ),
      items: const [
        PopupMenuItem(value: 'paste', child: Text('Paste')),
        PopupMenuDivider(),
        PopupMenuItem(value: 'layout', child: Text('Layout...')),
        PopupMenuItem(value: 'reset', child: Text('Reset Slide')),
        PopupMenuDivider(),
        PopupMenuItem(value: 'format_bg', child: Text('Format Background...')),
        PopupMenuItem(value: 'grid_guides', child: Text('Grid and Guides...')),
      ],
    ).then((val) async {
      if (val == null) return;
      final presNotifier = ref.read(presentationControllerProvider.notifier);
      if (val == 'reset') {
        presNotifier.resetSlide(slideIndex);
      } else if (val == 'format_bg') {
        ref.read(ribbonControllerProvider.notifier).setTab('Design');
      } else if (val == 'layout') {
        presNotifier.changeSlideLayout(
          slideIndex,
          SlideLayoutType.titleAndContent,
        );
      } else if (val == 'grid_guides') {
        final settings = ref.read(settingsControllerProvider.notifier);
        final next = !ref.read(settingsControllerProvider).showGrid;
        await settings.setShowGrid(next);
        messenger.showSnackBar(
          SnackBar(content: Text(next ? 'Grid shown' : 'Grid hidden')),
        );
      } else if (val == 'paste') {
        final data = await Clipboard.getData('text/plain');
        final text = data?.text?.trim() ?? '';
        if (text.isEmpty) return;
        presNotifier.addElement(
          slideIndex,
          SlideElement(
            id: const Uuid().v4(),
            type: SlideElementType.text,
            x: 100,
            y: 100,
            width: 360,
            height: 90,
            text: text,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final hideInk = ref.watch(hideInkProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    final currentSlideIndex =
        editorState.currentSlideIndex < presentation.slides.length
        ? editorState.currentSlideIndex
        : 0;
    final currentSlide = presentation.slides[currentSlideIndex];

    // PowerPoint-style 20-unit grid. Snap is applied as objects are dragged.
    double snap(double value) =>
        settings.snapToGrid ? (value / 20).round() * 20.0 : value;

    final Widget slideSurface = Container(
      width: 800,
      height: 600, // 4:3 standard aspect ratio (800 x 600)
      decoration: BoxDecoration(
        color: currentSlide.backgroundColor ?? presentation.slideBackground,
        borderRadius: BorderRadius.circular(2.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (!presentation.hideBackgroundGraphics) ...[
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 10,
              child: IgnorePointer(
                child: Container(color: presentation.themePrimary),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 6,
              child: IgnorePointer(
                child: Container(
                  color: presentation.themeSecondary.withValues(alpha: 0.55),
                ),
              ),
            ),
          ],
          if (settings.showGrid)
            const Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _GridPainter())),
            ),
          if (editorState.showGuides)
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _GuidesPainter()),
              ),
            ),
          ...currentSlide.elements.map((element) {
            final bool isSelected = editorState.selectedElementId == element.id;

            return _SelectableSlideElement(
              key: ValueKey(element.id),
              element: element,
              isSelected: isSelected,
              animationPainterActive: editorState.isAnimationPainterActive,
              onSelect: () {
                final painter = editorState.animationPainterEffects;
                if (painter.isNotEmpty) {
                  final isSource = painter.every(
                    (animation) => animation.elementId == element.id,
                  );
                  if (isSource) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Animation Painter: choose a '
                          'different object.',
                        ),
                        duration: Duration(milliseconds: 900),
                      ),
                    );
                    return;
                  }
                  presNotifier.applyAnimationPainter(
                    currentSlideIndex,
                    element.id,
                    painter,
                  );
                  editorNotifier.clearAnimationPainter();
                  editorNotifier.selectElement(element.id);
                  editorNotifier.toggleAnimationPane(true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Animation Painter applied '
                        '${painter.length} '
                        '${painter.length == 1 ? 'effect' : 'effects'}.',
                      ),
                      duration: const Duration(milliseconds: 1000),
                    ),
                  );
                  return;
                }
                editorNotifier.selectElement(element.id);
              },
              onBoundsChanged: (x, y, w, h, rot) {
                presNotifier.updateElementBounds(
                  currentSlideIndex,
                  element.id,
                  x: snap(x),
                  y: snap(y),
                  width: snap(w).clamp(20.0, 800.0),
                  height: snap(h).clamp(20.0, 600.0),
                  rotation: rot,
                );
              },
              onTextChanged: (newText) {
                presNotifier.updateElementText(
                  currentSlideIndex,
                  element.id,
                  newText,
                );
              },
              onDelete: () {
                presNotifier.deleteElement(currentSlideIndex, element.id);
                editorNotifier.selectElement(null);
              },
              onBringToFront: () {
                presNotifier.bringElementToFront(currentSlideIndex, element.id);
              },
              onSendToBack: () {
                presNotifier.sendElementToBack(currentSlideIndex, element.id);
              },
            );
          }),
          if (!hideInk && currentSlide.inkStrokes.isNotEmpty)
            Positioned.fill(
              child: SlideInkOverlay(strokes: currentSlide.inkStrokes),
            ),
        ],
      ),
    );

    Widget displayedSurface = slideSurface;
    if (editorState.displayMode == SlideDisplayMode.grayscale) {
      displayedSurface = ColorFiltered(
        colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
        child: slideSurface,
      );
    } else if (editorState.displayMode == SlideDisplayMode.pureBlackAndWhite) {
      displayedSurface = ColorFiltered(
        colorFilter: const ColorFilter.matrix(_blackWhiteMatrix),
        child: slideSurface,
      );
    }

    final bool fitToWindow = editorState.isFitToWindow;
    final bool showRuler = editorState.showRuler;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.delete) {
          if (editorState.selectedElementId != null) {
            presNotifier.deleteElement(
              currentSlideIndex,
              editorState.selectedElementId!,
            );
            editorNotifier.selectElement(null);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () => editorNotifier.selectElement(null),
        onLongPressStart: (details) => _showSlideContextMenu(
          context,
          details.globalPosition,
          ref,
          currentSlideIndex,
        ),
        onSecondaryTapUp: (details) => _showSlideContextMenu(
          context,
          details.globalPosition,
          ref,
          currentSlideIndex,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (useMobileLayout(context)) {
                      return _MobileSlideViewport(
                        surface: displayedSurface,
                        zoomPercent: editorState.zoomPercent,
                        fitToWindow: editorState.isFitToWindow,
                      );
                    }
                    final EdgeInsets rulerPadding = EdgeInsets.only(
                      top: showRuler ? 18 : 0,
                      left: showRuler ? 18 : 0,
                    );
                    final availableWidth = math.max(
                      0.0,
                      constraints.maxWidth - rulerPadding.horizontal,
                    );
                    final availableHeight = math.max(
                      0.0,
                      constraints.maxHeight - rulerPadding.vertical,
                    );
                    const slidePadding = 16.0;
                    final manualScale = editorState.zoomPercent / 100.0;

                    Widget desktopView;
                    if (fitToWindow) {
                      final fitScale = math.min(
                        math.max(0.0, availableWidth - slidePadding * 2) / 800,
                        math.max(0.0, availableHeight - slidePadding * 2) / 600,
                      );
                      final reportedZoom =
                          (fitScale * 100).clamp(20.0, 200.0);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (context.mounted) {
                          editorNotifier.setFitZoomPercent(reportedZoom);
                        }
                      });
                      desktopView = Padding(
                        padding: rulerPadding,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(slidePadding),
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: displayedSurface,
                            ),
                          ),
                        ),
                      );
                    } else {
                      desktopView = Padding(
                        padding: rulerPadding,
                        child: SingleChildScrollView(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth: availableWidth,
                                minHeight: availableHeight,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(slidePadding),
                                child: Center(
                                  child: SizedBox(
                                    width: 800 * manualScale,
                                    height: 600 * manualScale,
                                    child: FittedBox(
                                      fit: BoxFit.fill,
                                      child: displayedSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    // Ctrl+wheel always zooms. A plain wheel zooms while the
                    // whole slide is already visible; once the slide is larger
                    // than the workspace it scrolls normally.
                    final wheelCanZoom =
                        fitToWindow ||
                        (800 * manualScale <=
                                availableWidth - slidePadding * 2 &&
                            600 * manualScale <=
                                availableHeight - slidePadding * 2);
                    return Listener(
                      onPointerSignal: (signal) {
                        if (signal is! PointerScrollEvent) return;
                        final ctrlHeld =
                            HardwareKeyboard.instance.isControlPressed;
                        if (!ctrlHeld && !wheelCanZoom) return;
                        final delta = signal.scrollDelta.dy;
                        if (delta == 0) return;
                        final factor = delta < 0 ? 1.1 : 1 / 1.1;
                        final next =
                            (editorState.zoomPercent * factor)
                                .roundToDouble()
                                .clamp(20.0, 200.0);
                        editorNotifier.setZoom(next);
                      },
                      child: desktopView,
                    );
                  },
                ),
              ),
            ),
            if (showRuler)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 18,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: const _RulerPainter(horizontal: true),
                  ),
                ),
              ),
            if (showRuler)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 18,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: const _RulerPainter(horizontal: false),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MobileSlideViewport extends StatefulWidget {
  final Widget surface;
  final double zoomPercent;
  final bool fitToWindow;
  const _MobileSlideViewport({
    required this.surface,
    required this.zoomPercent,
    required this.fitToWindow,
  });

  @override
  State<_MobileSlideViewport> createState() => _MobileSlideViewportState();
}

class _MobileSlideViewportState extends State<_MobileSlideViewport> {
  final TransformationController _controller = TransformationController();
  bool _panMode = false;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncScale);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyExternalZoom();
    });
  }

  void _syncScale() {
    final next = _controller.value.getMaxScaleOnAxis();
    if ((next - _scale).abs() > 0.01 && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _scale = next);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant _MobileSlideViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.zoomPercent != widget.zoomPercent ||
        oldWidget.fitToWindow != widget.fitToWindow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyExternalZoom();
      });
    }
  }

  void _applyExternalZoom() {
    if (widget.fitToWindow) {
      _fit();
      return;
    }
    final target = (widget.zoomPercent / 100.0).clamp(0.2, 5.0);
    if ((target - _scale).abs() < 0.02) return;
    _zoomTo(target);
  }

  @override
  void dispose() {
    _controller.removeListener(_syncScale);
    _controller.dispose();
    super.dispose();
  }

  void _zoomTo(double next) {
    final clamped = next.clamp(0.2, 5.0);
    final size = context.size;
    final center = size == null
        ? Offset.zero
        : Offset(size.width / 2, size.height / 2);
    final matrix = Matrix4.identity();
    matrix.setEntry(0, 0, clamped);
    matrix.setEntry(1, 1, clamped);
    matrix.setEntry(0, 3, (1 - clamped) * center.dx);
    matrix.setEntry(1, 3, (1 - clamped) * center.dy);
    _controller.value = matrix;
  }

  void _zoomBy(double factor) {
    _zoomTo(_scale * factor);
  }

  void _fit() {
    _controller.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            transformationController: _controller,
            minScale: 0.2,
            maxScale: 5.0,
            panEnabled: _panMode,
            scaleEnabled: true,
            boundaryMargin: const EdgeInsets.all(72),
            child: IgnorePointer(
              ignoring: _panMode,
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: FittedBox(fit: BoxFit.contain, child: widget.surface),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: Material(
            color: Colors.white.withValues(alpha: 0.94),
            elevation: 2,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Zoom out',
                    visualDensity: VisualDensity.compact,
                    onPressed: _scale <= 0.21 ? null : () => _zoomBy(0.8),
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  Text(
                    '${(_scale * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zoom in',
                    visualDensity: VisualDensity.compact,
                    onPressed: _scale >= 4.99 ? null : () => _zoomBy(1.25),
                    icon: const Icon(Icons.add, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Fit to screen',
                    visualDensity: VisualDensity.compact,
                    onPressed: _fit,
                    icon: const Icon(Icons.fit_screen, size: 18),
                  ),
                  IconButton(
                    tooltip: _panMode ? 'Stop panning' : 'Pan the canvas',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _panMode = !_panMode),
                    icon: Icon(
                      _panMode ? Icons.pan_tool : Icons.pan_tool_outlined,
                      size: 18,
                      color: _panMode ? AppColors.accent : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_panMode)
          const Positioned(
            left: 12,
            bottom: 14,
            child: IgnorePointer(
              child: Text(
                'Drag to pan â€¢ tap the hand to edit',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SelectableSlideElement extends ConsumerStatefulWidget {
  final SlideElement element;
  final bool isSelected;
  final bool animationPainterActive;
  final VoidCallback onSelect;
  final void Function(double x, double y, double w, double h, double rot)
  onBoundsChanged;
  final ValueChanged<String> onTextChanged;
  final VoidCallback onDelete;
  final VoidCallback onBringToFront;
  final VoidCallback onSendToBack;

  const _SelectableSlideElement({
    super.key,
    required this.element,
    required this.isSelected,
    required this.animationPainterActive,
    required this.onSelect,
    required this.onBoundsChanged,
    required this.onTextChanged,
    required this.onDelete,
    required this.onBringToFront,
    required this.onSendToBack,
  });

  @override
  ConsumerState<_SelectableSlideElement> createState() =>
      _SelectableSlideElementState();
}

class _SelectableSlideElementState
    extends ConsumerState<_SelectableSlideElement> {
  late TextEditingController _textController;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.element.text);
    _textController.addListener(_captureThesaurusSelection);
    _focusNode.addListener(_handleEditorFocusChange);
  }

  @override
  void didUpdateWidget(covariant _SelectableSlideElement oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.text != widget.element.text &&
        _textController.text != widget.element.text) {
      _textController.text = widget.element.text;
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_captureThesaurusSelection);
    _focusNode.removeListener(_handleEditorFocusChange);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Keeps the last real word selection available to Review > Thesaurus.
  ///
  /// Tapping a ribbon button moves focus out of the text box, which can
  /// collapse the controller selection. The snapshot therefore survives focus
  /// loss, but is cleared when the user puts a plain caret in the text box.
  void _captureThesaurusSelection() {
    final selection = _textController.selection;
    final text = _textController.text;
    _thesaurusDebug(
      'listener sel=$selection hasFocus=${_focusNode.hasFocus} text="$text"',
    );
    final hasRange =
        selection.isValid &&
        !selection.isCollapsed &&
        selection.start >= 0 &&
        selection.end <= text.length &&
        selection.end > selection.start;

    if (!hasRange) {
      // Losing focus to the ribbon can collapse the controller selection.
      // Keep the last range so Review > Thesaurus can still use it. A plain
      // caret placed in the text box is handled when the field regains focus.
      return;
    }

    var start = selection.start;
    var end = selection.end;
    while (start < end && text[start].trim().isEmpty) {
      start++;
    }
    while (end > start && text[end - 1].trim().isEmpty) {
      end--;
    }
    if (end <= start) return;

    var selected = text.substring(start, end);
    final wordMatch = RegExp(r"[A-Za-z]+(?:['-][A-Za-z]+)*")
        .firstMatch(selected);
    if (wordMatch != null) {
      final before = selected.substring(0, wordMatch.start);
      final after = selected.substring(wordMatch.end);
      // A selection that wraps a single word (perhaps with punctuation) is
      // narrowed to the word so the punctuation is preserved on replacement.
      if (before.trim().isEmpty && after.trim().isEmpty) {
        start += wordMatch.start;
        end = start + wordMatch.group(0)!.length;
        selected = wordMatch.group(0)!;
      }
    }
    if (selected.trim().isEmpty) return;

    _thesaurusDebug('captured range $start..$end "$selected"');
    ref
        .read(thesaurusSelectionProvider.notifier)
        .setSelection(
          ThesaurusSelection(
            slideIndex: ref.read(editorControllerProvider).currentSlideIndex,
            elementId: widget.element.id,
            text: text,
            start: start,
            end: end,
            selectedText: selected,
          ),
        );
  }

  void _handleEditorFocusChange() {
    _thesaurusDebug('focus hasFocus=${_focusNode.hasFocus}');
    if (!_focusNode.hasFocus) return;
    final selection = _textController.selection;
    if (!selection.isValid || selection.isCollapsed) {
      ref.read(thesaurusSelectionProvider.notifier).setSelection(null);
    }
  }

  void _thesaurusDebug(String message) {
    if (!Platform.isWindows) return;
    try {
      File(r'C:\Users\acer\AppData\Local\Temp\opencode\th_debug.log')
          .writeAsStringSync(
            '${DateTime.now().toIso8601String()} $message\n',
            mode: FileMode.append,
          );
    } catch (_) {
      // Diagnostics only.
    }
  }

  void _showFontDialog(BuildContext context) {
    final el = widget.element;
    final editorState = ref.read(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    String font = el.fontFamily;
    double size = el.fontSize;
    bool bold = el.isBold;
    bool italic = el.isItalic;
    bool underline = el.isUnderline;
    bool strike = el.isStrikethrough;
    bool shadow = el.hasShadow;
    Color color = el.fontColor;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => AlertDialog(
          title: const Text(
            'Font',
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
                Row(
                  children: [
                    const Text('Font: '),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: font,
                      items:
                          [
                                'Calibri',
                                'Arial',
                                'Segoe UI',
                                'Times New Roman',
                                'Verdana',
                                'Georgia',
                                'Consolas',
                              ]
                              .map(
                                (f) =>
                                    DropdownMenuItem(value: f, child: Text(f)),
                              )
                              .toList(),
                      onChanged: (v) => setDState(() => font = v ?? font),
                    ),
                    const Spacer(),
                    const Text('Size: '),
                    DropdownButton<double>(
                      value: size,
                      items:
                          [
                                12.0,
                                14.0,
                                16.0,
                                18.0,
                                20.0,
                                24.0,
                                28.0,
                                32.0,
                                36.0,
                                44.0,
                                60.0,
                              ]
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text('${s.toInt()}'),
                                ),
                              )
                              .toList(),
                      onChanged: (v) => setDState(() => size = v ?? size),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: bold,
                          onChanged: (v) => setDState(() => bold = v ?? false),
                        ),
                        const Text('Bold'),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: italic,
                          onChanged: (v) =>
                              setDState(() => italic = v ?? false),
                        ),
                        const Text('Italic'),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: underline,
                          onChanged: (v) =>
                              setDState(() => underline = v ?? false),
                        ),
                        const Text('Underline'),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: strike,
                          onChanged: (v) =>
                              setDState(() => strike = v ?? false),
                        ),
                        const Text('Strikethrough'),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: shadow,
                          onChanged: (v) =>
                              setDState(() => shadow = v ?? false),
                        ),
                        const Text('Shadow'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black26),
                    color: Colors.white,
                  ),
                  child: Text(
                    'Preview Sample Text',
                    style: TextStyle(
                      fontFamily: font,
                      fontSize: size.clamp(12.0, 28.0),
                      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                      decoration: TextDecoration.combine([
                        if (underline) TextDecoration.underline,
                        if (strike) TextDecoration.lineThrough,
                      ]),
                      color: color,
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
            TextButton(
              onPressed: () {
                presNotifier.updateElementFormatting(
                  editorState.currentSlideIndex,
                  el.id,
                  fontFamily: font,
                  fontSize: size,
                  isBold: bold,
                  isItalic: italic,
                  isUnderline: underline,
                  isStrikethrough: strike,
                  hasShadow: shadow,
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

  void _showHyperlinkDialog(SlideElement el) {
    final editorState = ref.read(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final controller = TextEditingController(text: el.linkUrl);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Insert Hyperlink',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 340,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Address',
              hintText: 'https://example.com',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        actions: [
          if (el.linkUrl.isNotEmpty)
            TextButton(
              onPressed: () {
                presNotifier.updateElementLink(
                  editorState.currentSlideIndex,
                  el.id,
                  '',
                );
                Navigator.pop(ctx);
              },
              child: const Text('Remove Link'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              presNotifier.updateElementLink(
                editorState.currentSlideIndex,
                el.id,
                controller.text.trim(),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Future<void> _openElementLink(SlideElement el) async {
    if (el.type == SlideElementType.zoom && el.zoomTargetSlide >= 0) {
      ref
          .read(editorControllerProvider.notifier)
          .selectSlide(el.zoomTargetSlide);
      return;
    }
    final target = el.linkUrl.isNotEmpty ? el.linkUrl : el.mediaPath;
    if (target.isEmpty) return;
    final uri = target.startsWith('http://') || target.startsWith('https://')
        ? Uri.parse(target)
        : Uri.file(target);
    if (!await canLaunchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Cannot open $target')));
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showElementDataDialog(SlideElement el) {
    final editorState = ref.read(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    if (el.type == SlideElementType.chart) {
      final labels = el.chartLabels.isEmpty
          ? const ['Category 1', 'Category 2', 'Category 3', 'Category 4']
          : el.chartLabels;
      final values = el.chartValues.isEmpty
          ? const [4.0, 2.0, 3.0, 4.5]
          : el.chartValues;
      final knownKinds = {'column', 'bar', 'pie', 'line'};
      final iconKind = el.iconName.toLowerCase();
      final textIsKind = {'Column', 'Bar', 'Pie', 'Line'}.contains(el.text);
      final kind = knownKinds.contains(iconKind)
          ? iconKind
          : (textIsKind ? el.text.toLowerCase() : 'column');
      final title = textIsKind
          ? '${el.text} Chart'
          : (el.text.trim().isEmpty ? 'Chart' : el.text);

      final titleController = TextEditingController(text: title);
      final labelControllers = labels
          .map((v) => TextEditingController(text: v))
          .toList();
      final valueControllers = values
          .map((v) => TextEditingController(text: v.toStringAsFixed(v % 1 == 0 ? 0 : 1)))
          .toList();

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit Chart Data'),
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
                presNotifier.updateElementData(
                  editorState.currentSlideIndex,
                  el.id,
                  text: titleController.text.trim().isEmpty ? 'Chart' : titleController.text.trim(),
                  chartLabels: labelControllers
                      .map((c) => c.text.trim())
                      .toList(),
                  chartValues: valueControllers
                      .map((c) => double.tryParse(c.text.trim()) ?? 0.0)
                      .toList(),
                );
                presNotifier.updateElementData(
                  editorState.currentSlideIndex,
                  el.id,
                  iconName: kind,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      );
      return;
    }

    if (el.type == SlideElementType.smartart) {
      final fallback = el.text == 'Cycle'
          ? ['Plan', 'Do', 'Check']
          : el.text == 'Hierarchy'
          ? ['Top', 'Left', 'Right']
          : ['Start', 'Process', 'Finish'];
      final steps = el.smartArtSteps.isEmpty ? fallback : el.smartArtSteps;
      final controllers = steps
          .map((v) => TextEditingController(text: v))
          .toList();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit SmartArt Text'),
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
                presNotifier.updateElementData(
                  editorState.currentSlideIndex,
                  el.id,
                  smartArtSteps: controllers.map((c) => c.text.trim()).toList(),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      );
      return;
    }

    // Table data: resize and edit every cell.
    int rowCount = el.rows.clamp(1, 30);
    int columnCount = el.columns.clamp(1, 20);
    List<List<String>> cells = List.generate(
      rowCount,
      (r) => List<String>.generate(columnCount, (c) {
        if (r < el.cellTexts.length && c < el.cellTexts[r].length) {
          return el.cellTexts[r][c];
        }
        return '';
      }),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Edit Table Data'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Rows',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (value) {
                            final next = int.tryParse(value);
                            if (next == null) return;
                            setState(() {
                              rowCount = next.clamp(1, 30);
                              cells = List.generate(
                                rowCount,
                                (r) => List<String>.generate(
                                  columnCount,
                                  (c) => r < cells.length && c < cells[r].length
                                      ? cells[r][c]
                                      : '',
                                ),
                              );
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Columns',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (value) {
                            final next = int.tryParse(value);
                            if (next == null) return;
                            setState(() {
                              columnCount = next.clamp(1, 20);
                              cells = List.generate(
                                rowCount,
                                (r) => List<String>.generate(
                                  columnCount,
                                  (c) => r < cells.length && c < cells[r].length
                                      ? cells[r][c]
                                      : '',
                                ),
                              );
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Table(
                    border: TableBorder.all(color: const Color(0xFFB7C7D9)),
                    children: List.generate(rowCount, (r) {
                      return TableRow(
                        children: List.generate(columnCount, (c) {
                          return SizedBox(
                            width: 80,
                            child: TextFormField(
                              initialValue: cells[r][c],
                              decoration: const InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.all(4),
                              ),
                              onChanged: (value) => cells[r][c] = value,
                            ),
                          );
                        }),
                      );
                    }),
                  ),
                ],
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
                presNotifier.updateElementData(
                  editorState.currentSlideIndex,
                  el.id,
                  rows: rowCount,
                  columns: columnCount,
                  cellTexts: cells,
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

  void _showParagraphDialog(BuildContext context) {
    final el = widget.element;
    final editorState = ref.read(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    TextAlign align = el.alignment;
    double spacing = el.lineSpacing;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDState) => AlertDialog(
          title: const Text(
            'Paragraph',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alignment:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              DropdownButton<TextAlign>(
                value: align,
                items: const [
                  DropdownMenuItem(value: TextAlign.left, child: Text('Left')),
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
                onChanged: (v) => setDState(() => align = v ?? align),
              ),
              const SizedBox(height: 10),
              const Text(
                'Line Spacing:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              DropdownButton<double>(
                value: spacing,
                items: const [
                  DropdownMenuItem(value: 1.0, child: Text('Single (1.0)')),
                  DropdownMenuItem(value: 1.2, child: Text('1.2 Lines')),
                  DropdownMenuItem(value: 1.5, child: Text('1.5 Lines')),
                  DropdownMenuItem(value: 2.0, child: Text('Double (2.0)')),
                ],
                onChanged: (v) => setDState(() => spacing = v ?? spacing),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                presNotifier.updateElementFormatting(
                  editorState.currentSlideIndex,
                  el.id,
                  alignment: align,
                  lineSpacing: spacing,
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

  void _showContextMenu(BuildContext context, Offset globalPos) {
    final el = widget.element;
    final editorState = ref.read(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPos.dx,
        globalPos.dy,
        globalPos.dx + 1,
        globalPos.dy + 1,
      ),
      items: [
        // Mini Toolbar row as first item
        PopupMenuItem<String>(
          enabled: false,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.format_bold, size: 16),
                onPressed: () {
                  presNotifier.updateElementFormatting(
                    editorState.currentSlideIndex,
                    el.id,
                    isBold: !el.isBold,
                  );
                  Navigator.pop(context);
                },
              ),
              IconButton(
                icon: const Icon(Icons.format_italic, size: 16),
                onPressed: () {
                  presNotifier.updateElementFormatting(
                    editorState.currentSlideIndex,
                    el.id,
                    isItalic: !el.isItalic,
                  );
                  Navigator.pop(context);
                },
              ),
              IconButton(
                icon: const Icon(Icons.format_underlined, size: 16),
                onPressed: () {
                  presNotifier.updateElementFormatting(
                    editorState.currentSlideIndex,
                    el.id,
                    isUnderline: !el.isUnderline,
                  );
                  Navigator.pop(context);
                },
              ),
              IconButton(
                icon: const Icon(Icons.format_align_left, size: 16),
                onPressed: () {
                  presNotifier.updateElementFormatting(
                    editorState.currentSlideIndex,
                    el.id,
                    alignment: TextAlign.left,
                  );
                  Navigator.pop(context);
                },
              ),
              IconButton(
                icon: const Icon(Icons.format_align_center, size: 16),
                onPressed: () {
                  presNotifier.updateElementFormatting(
                    editorState.currentSlideIndex,
                    el.id,
                    alignment: TextAlign.center,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'cut', child: Text('Cut')),
        const PopupMenuItem(value: 'copy', child: Text('Copy')),
        const PopupMenuItem(
          value: 'paste',
          child: Text('Paste (Keep Source Formatting)'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'font', child: Text('Font...')),
        const PopupMenuItem(value: 'paragraph', child: Text('Paragraph...')),
        const PopupMenuItem(
          value: 'bullets',
          child: Text('Bullets & Numbering'),
        ),
        const PopupMenuItem(value: 'hyperlink', child: Text('Hyperlink...')),
        if (el.type == SlideElementType.chart ||
            el.type == SlideElementType.smartart)
          const PopupMenuItem(value: 'edit_data', child: Text('Edit Data...')),
        if (el.type == SlideElementType.table)
          const PopupMenuItem(
            value: 'edit_table',
            child: Text('Edit Table...'),
          ),
        if (el.linkUrl.isNotEmpty || el.mediaPath.isNotEmpty)
          const PopupMenuItem(value: 'open_link', child: Text('Open Link')),
        const PopupMenuItem(value: 'comment', child: Text('New Comment')),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'front', child: Text('Bring to Front')),
        const PopupMenuItem(value: 'back', child: Text('Send to Back')),
        const PopupMenuItem(
          value: 'format_shape',
          child: Text('Format Shape...'),
        ),
      ],
    ).then((val) {
      if (val == null) return;
      if (val == 'cut') {
        widget.onDelete();
      } else if (val == 'copy') {
        Clipboard.setData(ClipboardData(text: el.text));
      } else if (val == 'paste') {
        Clipboard.getData('text/plain').then((data) {
          if (data?.text != null) {
            presNotifier.updateElementText(
              editorState.currentSlideIndex,
              el.id,
              '${el.text} ${data!.text}',
            );
          }
        });
      } else if (val == 'font') {
        if (context.mounted) _showFontDialog(context);
      } else if (val == 'paragraph') {
        if (context.mounted) _showParagraphDialog(context);
      } else if (val == 'front') {
        widget.onBringToFront();
      } else if (val == 'back') {
        widget.onSendToBack();
      } else if (val == 'format_shape') {
        editorNotifier.toggleFormatTextPane(true);
      } else if (val == 'bullets') {
        presNotifier.updateElementFormatting(
          editorState.currentSlideIndex,
          el.id,
          isBullet: !el.isBullet,
        );
      } else if (val == 'comment') {
        presNotifier.updateSlideNotes(
          editorState.currentSlideIndex,
          '${ref.read(presentationControllerProvider).slides[editorState.currentSlideIndex].notes}\n[Comment on ${el.id}]',
        );
      } else if (val == 'hyperlink') {
        if (context.mounted) _showHyperlinkDialog(el);
      } else if (val == 'edit_data') {
        if (context.mounted) _showElementDataDialog(el);
      } else if (val == 'edit_table') {
        if (context.mounted) {
          showTableEditorSheet(
            context,
            slideIndex: editorState.currentSlideIndex,
            elementId: el.id,
          );
        }
      } else if (val == 'open_link') {
        _openElementLink(el);
      }
    });
  }

  Widget _buildElementContent(SlideElement el, bool isTitle) {
    switch (el.type) {
      case SlideElementType.image:
        return _buildImage(el);
      case SlideElementType.table:
        return _buildTable(el);
      case SlideElementType.shape:
        return ShapePainterWidget(
          shapeType: el.text.isEmpty ? 'Rectangle' : el.text,
          color: el.fillColor,
          borderColor: el.outlineColor,
          borderWidth: 1.2,
        );
      case SlideElementType.audio:
        return _buildMediaTile(el, Icons.audiotrack, 'Audio');
      case SlideElementType.video:
        return _buildMediaTile(el, Icons.videocam, 'Video');
      case SlideElementType.zoom:
        return _buildMediaTile(
          el,
          Icons.zoom_in,
          el.text.isEmpty ? 'Zoom' : el.text,
        );
      case SlideElementType.model3d:
        return _buildMediaTile(
          el,
          Icons.view_in_ar,
          el.text.isEmpty ? '3D Model' : el.text,
        );
      case SlideElementType.chart:
        return _buildChart(el);
      case SlideElementType.smartart:
        return _buildSmartArt(el);
      case SlideElementType.text:
        return _buildTextField(el, isTitle);
      case SlideElementType.icon:
        return _buildIcon(el);
    }
  }

  Widget _buildIcon(SlideElement el) {
    return Center(
      child: Icon(
        insertIconFor(el.iconName.isEmpty ? el.text : el.iconName),
        size: math.min(el.width, el.height) * 0.55,
        color: el.fontColor,
      ),
    );
  }

  Widget _buildSmartArt(SlideElement el) {
    final String kind = el.text.isEmpty ? 'Process' : el.text;
    final fallback = switch (kind) {
      'Cycle' => ['Plan', 'Do', 'Check'],
      'Hierarchy' => ['Top', 'Left', 'Right'],
      _ => ['Start', 'Process', 'Finish'],
    };
    final steps = el.smartArtSteps.isEmpty ? fallback : el.smartArtSteps;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            kind,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2E5B9A),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE6F2),
                      border: Border.all(color: const Color(0xFF5B7FB0)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Center(
                      child: Text(
                        steps[i],
                        style: const TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 12,
                          color: Color(0xFF22364D),
                        ),
                      ),
                    ),
                  ),
                ),
                if (i < steps.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: Color(0xFF5B7FB0),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChart(SlideElement el) {
    final knownKinds = {'column', 'bar', 'pie', 'line'};
    final iconKind = el.iconName.toLowerCase();
    final textIsKind = {'Column', 'Bar', 'Pie', 'Line'}.contains(el.text);
    final kind = knownKinds.contains(iconKind)
        ? iconKind
        : (textIsKind ? el.text.toLowerCase() : 'column');
    final title = textIsKind
        ? '${el.text} Chart'
        : (el.text.trim().isEmpty ? 'Chart' : el.text);

    final values = el.chartValues.isEmpty
        ? const <double>[4.3, 2.5, 3.5, 4.5]
        : el.chartValues;
    final labels = el.chartLabels.isEmpty
        ? List<String>.generate(values.length, (i) => 'Category ${i + 1}')
        : el.chartLabels;
    final count = math.min(values.length, labels.length);
    final safeValues = values.take(count).toList();
    final safeLabels = labels.take(count).toList();
    final double maxValue = safeValues
        .fold<double>(0, (m, v) => math.max(m, v.abs()))
        .clamp(1.0, double.maxFinite);

    Widget chartBody;
    if (kind == 'pie') {
      chartBody = Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _PiePainter(safeValues),
          ),
        ),
      );
    } else if (kind == 'line') {
      chartBody = Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: CustomPaint(
          size: Size.infinite,
          painter: _LinePainter(safeValues),
        ),
      );
    } else if (kind == 'bar') {
      // Horizontal bar chart: categories on the left, bars extend to the right.
      chartBody = LayoutBuilder(
        builder: (context, constraints) {
          final rowHeight = constraints.maxHeight / math.max(1, safeValues.length);
          final barHeight = (rowHeight * 0.45).clamp(8.0, 28.0);
          final labelWidth = (constraints.maxWidth * 0.28).clamp(36.0, 96.0);
          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(safeValues.length, (i) {
              final pct = (safeValues[i].abs() / maxValue).clamp(0.0, 1.0);
              return SizedBox(
                height: rowHeight,
                child: Row(
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Text(
                        safeLabels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: Color(0xFF444444)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: pct.clamp(0.02, 1.0),
                          child: Container(
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: const Color(0xFF4472C4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 28,
                      child: Text(
                        _formatChartValue(safeValues[i]),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 9, color: Color(0xFF666666)),
                      ),
                    ),
                  ],
                ),
              );
            }),
          );
        },
      );
    } else {
      // Column chart.
      chartBody = LayoutBuilder(
        builder: (context, constraints) {
          final labelArea = 18.0;
          final barAreaHeight = (constraints.maxHeight - labelArea).clamp(20.0, constraints.maxHeight);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(safeValues.length, (i) {
              final pct = (safeValues[i].abs() / maxValue).clamp(0.0, 1.0);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: pct.clamp(0.02, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Color.lerp(
                                  const Color(0xFF4472C4),
                                  const Color(0xFF5B9BD5),
                                  i / math.max(1, safeValues.length - 1),
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 14,
                        child: Text(
                          safeLabels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 9, color: Color(0xFF555555)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          );
        },
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(child: chartBody),
        ],
      ),
    );
  }

  String _formatChartValue(double value) {
    if (value % 1 == 0) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  Widget _buildImage(SlideElement el) {
    if (el.imagePath.isEmpty) {
      return const Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 36,
          color: Color(0xFF9AA1AD),
        ),
      );
    }
    final bool isNetwork =
        el.imagePath.startsWith('http://') ||
        el.imagePath.startsWith('https://');
    return Center(
      child: isNetwork
          ? Image.network(
              el.imagePath,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                size: 36,
                color: Color(0xFF9AA1AD),
              ),
            )
          : Image.file(
              File(el.imagePath),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                size: 36,
                color: Color(0xFF9AA1AD),
              ),
            ),
    );
  }

  Widget _buildTable(SlideElement el) {
    return EditableSlideTable(
      element: el,
      isSelected: widget.isSelected,
      onSelect: widget.onSelect,
      onCellEditStart: () =>
          ref.read(presentationControllerProvider.notifier).beginCellEdit(),
      onCellChanged: (row, column, value) => ref
          .read(presentationControllerProvider.notifier)
          .updateElementCell(
            ref.read(editorControllerProvider).currentSlideIndex,
            el.id,
            row,
            column,
            value,
          ),
    );
  }

  Widget _buildMediaTile(SlideElement el, IconData icon, String label) {
    Future<void> open() async {
      final messenger = ScaffoldMessenger.of(context);
      if (el.type == SlideElementType.zoom && el.zoomTargetSlide >= 0) {
        ref
            .read(editorControllerProvider.notifier)
            .selectSlide(el.zoomTargetSlide);
        return;
      }
      final target = el.linkUrl.isNotEmpty ? el.linkUrl : el.mediaPath;
      if (target.isEmpty) return;
      final Uri uri =
          target.startsWith('http://') || target.startsWith('https://')
          ? Uri.parse(target)
          : Uri.file(target);
      if (!await canLaunchUrl(uri)) {
        messenger.showSnackBar(SnackBar(content: Text('Cannot open $target')));
        return;
      }
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    return InkWell(
      onTap: open,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1F2A3A),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 36, color: Colors.white),
              const SizedBox(height: 4),
              Text(
                el.mediaPath.isNotEmpty
                    ? el.mediaPath.split(RegExp(r'[\\/]')).last
                    : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 2),
              const Icon(Icons.open_in_new, size: 12, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }

  List<BoxShadow>? _effectShadow(SlideElement el) {
    switch (el.effectStyle) {
      case 'shadow':
        return const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 10,
            offset: Offset(4, 4),
          ),
        ];
      case 'soft':
        return const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ];
      case 'glow':
        return const [
          BoxShadow(
            color: Color(0x66D24726),
            blurRadius: 16,
            offset: Offset.zero,
          ),
        ];
      case 'bevel':
        return const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 4,
            offset: Offset(2, 3),
          ),
        ];
      default:
        return el.hasShadow
            ? const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 6,
                  offset: Offset(2, 2),
                ),
              ]
            : null;
    }
  }

  Alignment _verticalTextAlignment(String value) {
    switch (value) {
      case 'top':
        return const Alignment(0, -1);
      case 'bottom':
        return const Alignment(0, 1);
      default:
        return Alignment.center;
    }
  }

  Widget _buildTextField(SlideElement el, bool isTitle) {
    final style = TextStyle(
      fontFamily: el.fontFamily,
      fontSize: el.fontSize,
      fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
      fontStyle: el.isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: TextDecoration.combine([
        if (el.isUnderline) TextDecoration.underline,
        if (el.isStrikethrough) TextDecoration.lineThrough,
      ]),
      letterSpacing: el.letterSpacing,
      height: el.lineSpacing,
      color: el.fontColor,
      shadows: el.hasShadow
          ? const [
              Shadow(
                color: Color(0x77000000),
                blurRadius: 4,
                offset: Offset(2, 2),
              ),
            ]
          : null,
    );

    final columns = el.textColumns.clamp(1, 4);
    if (columns > 1) {
      final words = el.text
          .trim()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .toList();
      final perColumn = words.isEmpty ? 0 : (words.length / columns).ceil();
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(columns, (index) {
          final start = index * perColumn;
          final chunk = start >= words.length
              ? ''
              : words.skip(start).take(perColumn).join(' ');
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(chunk, style: style, textAlign: el.alignment),
            ),
          );
        }),
      );
    }

    return Container(
      alignment: isTitle
          ? Alignment.center
          : _verticalTextAlignment(el.verticalAlignment),
      child: TextField(
        controller: _textController,
        focusNode: _focusNode,
        maxLines: null,
        expands: false,
        textAlign: el.alignment,
        keyboardType: TextInputType.multiline,
        scrollPhysics: const NeverScrollableScrollPhysics(),
        style: style,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
          hintText: el.placeholderHint.isNotEmpty
              ? el.placeholderHint
              : 'Click to add text',
          hintStyle: TextStyle(
            fontFamily: el.fontFamily,
            fontSize: el.fontSize,
            color: const Color(0xFF888888),
          ),
        ),
        onTap: () {
          if (!widget.isSelected) {
            widget.onSelect();
          }
        },
        onChanged: (text) {
          widget.onTextChanged(text);
          final textPainter = TextPainter(
            text: TextSpan(
              text: text.isNotEmpty
                  ? text
                  : (el.placeholderHint.isNotEmpty
                        ? el.placeholderHint
                        : 'Click to add text'),
              style: TextStyle(
                fontFamily: el.fontFamily,
                fontSize: el.fontSize,
                fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
                letterSpacing: el.letterSpacing,
                height: el.lineSpacing,
              ),
            ),
            textDirection: TextDirection.ltr,
            textAlign: el.alignment,
          )..layout(maxWidth: math.max(20.0, el.width - 16.0));

          final measuredH = math.max(el.height, textPainter.height + 24.0);
          if (measuredH > el.height) {
            widget.onBoundsChanged(
              el.x,
              el.y,
              el.width,
              measuredH.clamp(20.0, 600.0),
              el.rotation,
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final el = widget.element;
    final bool mobile = useMobileLayout(context);
    final double anchor = mobile ? 24.0 : 4.0;
    final double edge = mobile ? 22.0 : 8.0;
    final bool isTitle =
        el.isPlaceholder &&
        el.placeholderHint.toLowerCase().contains('title') &&
        !el.placeholderHint.toLowerCase().contains('sub');

    return Positioned(
      left: el.x,
      top: el.y,
      width: el.width,
      height: el.height,
      child: Transform.rotate(
        angle: el.rotation * (math.pi / 180.0),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Content by element type
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: el.type == SlideElementType.shape
                      ? const Color(0x01000000)
                      : Colors.transparent,
                  boxShadow: _effectShadow(el),
                ),
                padding: el.type == SlideElementType.shape
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                alignment: isTitle ? Alignment.center : Alignment.topLeft,
                child: _buildElementContent(el, isTitle),
              ),
            ),

            // 2. Border-only drag area; keep the text content selectable.
            Positioned.fill(
              child: widget.isSelected
                  ? Stack(
                      children: [
                        IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFF3B82F6),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: edge,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onLongPressStart: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            onPanUpdate: (details) {
                              widget.onBoundsChanged(
                                el.x + details.delta.dx,
                                el.y + details.delta.dy,
                                el.width,
                                el.height,
                                el.rotation,
                              );
                            },
                            onSecondaryTapUp: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            child: Container(color: Colors.transparent),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: edge,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onLongPressStart: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            onPanUpdate: (details) {
                              widget.onBoundsChanged(
                                el.x + details.delta.dx,
                                el.y + details.delta.dy,
                                el.width,
                                el.height,
                                el.rotation,
                              );
                            },
                            onSecondaryTapUp: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            child: Container(color: Colors.transparent),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          top: edge,
                          bottom: edge,
                          width: edge,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onLongPressStart: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            onPanUpdate: (details) {
                              widget.onBoundsChanged(
                                el.x + details.delta.dx,
                                el.y + details.delta.dy,
                                el.width,
                                el.height,
                                el.rotation,
                              );
                            },
                            onSecondaryTapUp: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            child: Container(color: Colors.transparent),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: edge,
                          bottom: edge,
                          width: edge,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onLongPressStart: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            onPanUpdate: (details) {
                              widget.onBoundsChanged(
                                el.x + details.delta.dx,
                                el.y + details.delta.dy,
                                el.width,
                                el.height,
                                el.rotation,
                              );
                            },
                            onSecondaryTapUp: (details) => _showContextMenu(
                              context,
                              details.globalPosition,
                            ),
                            child: Container(color: Colors.transparent),
                          ),
                        ),
                      ],
                    )
                  : GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: widget.onSelect,
                      onLongPressStart: (details) =>
                          _showContextMenu(context, details.globalPosition),
                      onSecondaryTapUp: (details) =>
                          _showContextMenu(context, details.globalPosition),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color(0x33000000),
                            width: 1.0,
                          ),
                        ),
                      ),
                    ),
            ),

            // The Animation Painter must receive the very next object click,
            // even when that object is not selected yet.
            if (!widget.isSelected && widget.animationPainterActive)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: widget.onSelect,
                  onSecondaryTapUp: (details) =>
                      _showContextMenu(context, details.globalPosition),
                ),
              )
            else if (!widget.isSelected)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.deferToChild,
                  onSecondaryTapUp: (details) =>
                      _showContextMenu(context, details.globalPosition),
                ),
              ),

            // 8 Handles + Rotation handle when selected
            if (widget.isSelected) ...[
              // Rotation Handle top center
              Positioned(
                top: -(anchor + (mobile ? 22 : 18)),
                left: el.width / 2 - (mobile ? 22 : 5),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPressStart: (details) =>
                      _showContextMenu(context, details.globalPosition),
                  onPanUpdate: (details) {
                    widget.onBoundsChanged(
                      el.x,
                      el.y,
                      el.width,
                      el.height,
                      (el.rotation + details.delta.dx).clamp(-180.0, 180.0),
                    );
                  },
                  child: SizedBox(
                    width: mobile ? 44 : 10,
                    height: mobile ? 44 : 10,
                    child: Center(
                      child: Container(
                        width: mobile ? 16 : 10,
                        height: mobile ? 16 : 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFF107C41),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Top-Left
              Positioned(
                top: -anchor,
                left: -anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x + dx,
                    el.y + dy,
                    math.max(20.0, el.width - dx),
                    math.max(20.0, el.height - dy),
                    el.rotation,
                  );
                }),
              ),

              // Top-Center
              Positioned(
                top: -anchor,
                left: el.width / 2 - anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x,
                    el.y + dy,
                    el.width,
                    math.max(20.0, el.height - dy),
                    el.rotation,
                  );
                }),
              ),

              // Top-Right
              Positioned(
                top: -anchor,
                right: -anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x,
                    el.y + dy,
                    math.max(20.0, el.width + dx),
                    math.max(20.0, el.height - dy),
                    el.rotation,
                  );
                }),
              ),

              // Middle-Right
              Positioned(
                top: el.height / 2 - anchor,
                right: -anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x,
                    el.y,
                    math.max(20.0, el.width + dx),
                    el.height,
                    el.rotation,
                  );
                }),
              ),

              // Bottom-Right
              Positioned(
                bottom: -anchor,
                right: -anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x,
                    el.y,
                    math.max(20.0, el.width + dx),
                    math.max(20.0, el.height + dy),
                    el.rotation,
                  );
                }),
              ),

              // Bottom-Center
              Positioned(
                bottom: -anchor,
                left: el.width / 2 - anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x,
                    el.y,
                    el.width,
                    math.max(20.0, el.height + dy),
                    el.rotation,
                  );
                }),
              ),

              // Bottom-Left
              Positioned(
                bottom: -anchor,
                left: -anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x + dx,
                    el.y,
                    math.max(20.0, el.width - dx),
                    math.max(20.0, el.height + dy),
                    el.rotation,
                  );
                }),
              ),

              // Middle-Left
              Positioned(
                top: el.height / 2 - anchor,
                left: -anchor,
                child: _buildHandle((dx, dy) {
                  widget.onBoundsChanged(
                    el.x + dx,
                    el.y,
                    math.max(20.0, el.width - dx),
                    el.height,
                    el.rotation,
                  );
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHandle(void Function(double dx, double dy) onDrag) {
    final mobile = useMobileLayout(context);
    final hit = mobile ? 48.0 : 8.0;
    final visual = mobile ? 16.0 : 8.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (details) =>
          _showContextMenu(context, details.globalPosition),
      onPanUpdate: (details) => onDrag(details.delta.dx, details.delta.dy),
      child: SizedBox(
        width: hit,
        height: hit,
        child: Center(
          child: Container(
            width: visual,
            height: visual,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: AppColors.accent,
                width: mobile ? 2.5 : 1.5,
              ),
              borderRadius: BorderRadius.circular(mobile ? 3 : 0),
            ),
          ),
        ),
      ),
    );
  }
}

class _PiePainter extends CustomPainter {
  final List<double> values;
  const _PiePainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, v) => sum + v);
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    double start = -math.pi / 2;
    for (int i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * values[i] / total;
      final paint = Paint()
        ..color = Color.lerp(
          const Color(0xFF4472C4),
          const Color(0xFFED7D31),
          i / (values.length - 1),
        )!
        ..style = PaintingStyle.fill;
      canvas.drawArc(rect, start, sweep, true, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter old) => old.values != values;
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 0.6;
    const step = 20.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => false;
}

/// Luminance weights used to build the grayscale/black-and-white filters.
const List<double> _grayscaleMatrix = <double>[
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
];

const List<double> _blackWhiteMatrix = <double>[
  0.2126,
  0.7152,
  0.0722,
  0,
  -128,
  0.2126,
  0.7152,
  0.0722,
  0,
  -128,
  0.2126,
  0.7152,
  0.0722,
  0,
  -128,
  0,
  0,
  0,
  1,
  0,
];

/// Draws slide margin and center alignment guides.
class _GuidesPainter extends CustomPainter {
  const _GuidesPainter();
  @override
  void paint(Canvas canvas, Size size) {
    const marginRatio = 0.05;
    final marginPaint = Paint()
      ..color = const Color(0x665B9BD5)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    final centerPaint = Paint()
      ..color = const Color(0x88777777)
      ..strokeWidth = 0.8;
    final left = size.width * marginRatio;
    final right = size.width * (1 - marginRatio);
    final top = size.height * marginRatio;
    final bottom = size.height * (1 - marginRatio);
    // Four inset margin boundaries.
    canvas.drawRect(Rect.fromLTRB(left, top, right, bottom), marginPaint);
    // Horizontal and vertical center alignment guides.
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      centerPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      centerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GuidesPainter oldDelegate) => false;
}

/// Simple ruler strip shown along the top/left edge of the canvas.
class _RulerPainter extends CustomPainter {
  final bool horizontal;
  const _RulerPainter({required this.horizontal});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFF8F7F6);
    canvas.drawRect(Offset.zero & size, bg);

    final border = Paint()
      ..color = const Color(0xFFE1DFDD)
      ..strokeWidth = 1;
    if (horizontal) {
      canvas.drawLine(
        Offset(0, size.height - 0.5),
        Offset(size.width, size.height - 0.5),
        border,
      );
    } else {
      canvas.drawLine(
        Offset(size.width - 0.5, 0),
        Offset(size.width - 0.5, size.height),
        border,
      );
    }

    final tick = Paint()
      ..color = const Color(0xFF8A8886)
      ..strokeWidth = 0.8;
    final labelStyle = const TextStyle(
      fontSize: 7,
      color: Color(0xFF8A8886),
      fontFamily: 'Segoe UI',
    );

    const step = 16.0;
    final length = horizontal ? size.width : size.height;
    for (double pos = step; pos < length; pos += step) {
      final bool major = (pos / step).round() % 5 == 0;
      final double tickLen = major ? 8 : 4;
      if (horizontal) {
        canvas.drawLine(
          Offset(pos, size.height),
          Offset(pos, size.height - tickLen),
          tick,
        );
        if (major) {
          final tp = TextPainter(
            text: TextSpan(text: '${(pos / step).round()}', style: labelStyle),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(pos + 1, 1));
        }
      } else {
        canvas.drawLine(
          Offset(size.width, pos),
          Offset(size.width - tickLen, pos),
          tick,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RulerPainter oldDelegate) =>
      oldDelegate.horizontal != horizontal;
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  const _LinePainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E7EE)
      ..strokeWidth = 1;
    for (int i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final points = <Offset>[
      for (int i = 0; i < values.length; i++)
        Offset(
          size.width * (i + 0.5) / values.length,
          size.height * (1 - values[i] / 100),
        ),
    ];
    final linePaint = Paint()
      ..color = const Color(0xFF4472C4)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], linePaint);
    }
    final dotPaint = Paint()..color = const Color(0xFFED7D31);
    for (final p in points) {
      canvas.drawCircle(p, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.values != values;
}

