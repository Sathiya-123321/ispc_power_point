import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';

class SlideCanvas extends ConsumerWidget {
  const SlideCanvas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    final currentSlideIndex = editorState.currentSlideIndex < presentation.slides.length
        ? editorState.currentSlideIndex
        : 0;
    final currentSlide = presentation.slides[currentSlideIndex];
    final double zoomScale = editorState.zoomPercent / 100.0;

    final scrollController = ScrollController();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.delete) {
          if (editorState.selectedElementId != null) {
            presNotifier.deleteElement(currentSlideIndex, editorState.selectedElementId!);
            editorNotifier.selectElement(null);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () => editorNotifier.selectElement(null),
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
          child: Scrollbar(
            controller: scrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: scrollController,
              scrollDirection: Axis.vertical,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                  child: Transform.scale(
                    scale: zoomScale,
                    child: Container(
                      width: 800,
                      height: 600, // 4:3 standard aspect ratio (800 x 600)
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2.0),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x3F000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: currentSlide.elements.map((element) {
                          final bool isSelected = editorState.selectedElementId == element.id;

                          return _SelectableSlideElement(
                            key: ValueKey(element.id),
                            element: element,
                            isSelected: isSelected,
                            onSelect: () => editorNotifier.selectElement(element.id),
                            onBoundsChanged: (x, y, w, h, rot) {
                              presNotifier.updateElementBounds(
                                currentSlideIndex,
                                element.id,
                                x: x,
                                y: y,
                                width: w,
                                height: h,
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
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectableSlideElement extends StatefulWidget {
  final SlideElement element;
  final bool isSelected;
  final VoidCallback onSelect;
  final void Function(double x, double y, double w, double h, double rot) onBoundsChanged;
  final ValueChanged<String> onTextChanged;

  const _SelectableSlideElement({
    super.key,
    required this.element,
    required this.isSelected,
    required this.onSelect,
    required this.onBoundsChanged,
    required this.onTextChanged,
  });

  @override
  State<_SelectableSlideElement> createState() => _SelectableSlideElementState();
}

class _SelectableSlideElementState extends State<_SelectableSlideElement> {
  late TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.element.text);
  }

  @override
  void didUpdateWidget(covariant _SelectableSlideElement oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.text != widget.element.text && _textController.text != widget.element.text) {
      _textController.text = widget.element.text;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final el = widget.element;

    return Positioned(
      left: el.x,
      top: el.y,
      width: el.width,
      height: el.height,
      child: Transform.rotate(
        angle: el.rotation * (math.pi / 180.0),
        child: GestureDetector(
          onTap: widget.onSelect,
          onPanUpdate: widget.isSelected
              ? (details) {
                  widget.onBoundsChanged(
                    el.x + details.delta.dx,
                    el.y + details.delta.dy,
                    el.width,
                    el.height,
                    el.rotation,
                  );
                }
              : null,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Element container with dashed/solid selection border
              Container(
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: widget.isSelected
                      ? Border.all(color: const Color(0xFF3B82F6), width: 1.5)
                      : Border.all(color: const Color(0xFFD0D0D0), width: 1.0),
                ),
                padding: const EdgeInsets.all(4.0),
                child: TextField(
                  controller: _textController,
                  maxLines: null,
                  expands: true,
                  textAlign: el.alignment,
                  style: TextStyle(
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
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: el.placeholderHint,
                    hintStyle: TextStyle(
                      fontFamily: el.fontFamily,
                      fontSize: el.fontSize,
                      color: const Color(0xFF888888),
                    ),
                  ),
                  onChanged: widget.onTextChanged,
                ),
              ),

              // 8 Handles + Rotation handle when selected
              if (widget.isSelected) ...[
                // Rotation Handle top center
                Positioned(
                  top: -22,
                  left: el.width / 2 - 5,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      widget.onBoundsChanged(
                        el.x,
                        el.y,
                        el.width,
                        el.height,
                        (el.rotation + details.delta.dx * 0.5) % 360,
                      );
                    },
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: Color(0xFF1D4ED8), width: 2),
                        ),
                      ),
                    ),
                  ),
                ),

                // Top-Left
                _buildResizeHandle(
                  Alignment.topLeft,
                  SystemMouseCursors.resizeUpLeftDownRight,
                  (dx, dy) => widget.onBoundsChanged(el.x + dx, el.y + dy, math.max(60, el.width - dx), math.max(30, el.height - dy), el.rotation),
                ),
                // Top-Center
                _buildResizeHandle(
                  Alignment.topCenter,
                  SystemMouseCursors.resizeUpDown,
                  (dx, dy) => widget.onBoundsChanged(el.x, el.y + dy, el.width, math.max(30, el.height - dy), el.rotation),
                ),
                // Top-Right
                _buildResizeHandle(
                  Alignment.topRight,
                  SystemMouseCursors.resizeUpRightDownLeft,
                  (dx, dy) => widget.onBoundsChanged(el.x, el.y + dy, math.max(60, el.width + dx), math.max(30, el.height - dy), el.rotation),
                ),
                // Center-Left
                _buildResizeHandle(
                  Alignment.centerLeft,
                  SystemMouseCursors.resizeLeftRight,
                  (dx, dy) => widget.onBoundsChanged(el.x + dx, el.y, math.max(60, el.width - dx), el.height, el.rotation),
                ),
                // Center-Right
                _buildResizeHandle(
                  Alignment.centerRight,
                  SystemMouseCursors.resizeLeftRight,
                  (dx, dy) => widget.onBoundsChanged(el.x, el.y, math.max(60, el.width + dx), el.height, el.rotation),
                ),
                // Bottom-Left
                _buildResizeHandle(
                  Alignment.bottomLeft,
                  SystemMouseCursors.resizeUpRightDownLeft,
                  (dx, dy) => widget.onBoundsChanged(el.x + dx, el.y, math.max(60, el.width - dx), math.max(30, el.height + dy), el.rotation),
                ),
                // Bottom-Center
                _buildResizeHandle(
                  Alignment.bottomCenter,
                  SystemMouseCursors.resizeUpDown,
                  (dx, dy) => widget.onBoundsChanged(el.x, el.y, el.width, math.max(30, el.height + dy), el.rotation),
                ),
                // Bottom-Right
                _buildResizeHandle(
                  Alignment.bottomRight,
                  SystemMouseCursors.resizeUpLeftDownRight,
                  (dx, dy) => widget.onBoundsChanged(el.x, el.y, math.max(60, el.width + dx), math.max(30, el.height + dy), el.rotation),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResizeHandle(
    Alignment alignment,
    MouseCursor cursor,
    void Function(double dx, double dy) onDrag,
  ) {
    return Align(
      alignment: alignment,
      child: MouseRegion(
        cursor: cursor,
        child: GestureDetector(
          onPanUpdate: (details) => onDrag(details.delta.dx, details.delta.dy),
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFF1D4ED8), width: 1.5),
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        ),
      ),
    );
  }
}
