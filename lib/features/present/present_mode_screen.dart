import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../state/presentation_controller.dart';
import '../../state/present_controller.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';

/// Full-screen presentation view.
class PresentModeScreen extends ConsumerStatefulWidget {
  const PresentModeScreen({super.key});

  @override
  ConsumerState<PresentModeScreen> createState() => _PresentModeScreenState();
}

class _PresentModeScreenState extends ConsumerState<PresentModeScreen> {
  // Pen / annotation state
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];
  Offset? _pointerPosition;

  // Toolbar auto-hide
  bool _toolbarVisible = true;
  Timer? _hideTimer;

  // Focus node for keyboard
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    ref.read(presentControllerProvider.notifier).resetAll();
    _resetHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _resetHideTimer() {
    _hideTimer?.cancel();
    if (!_toolbarVisible) setState(() => _toolbarVisible = true);
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toolbarVisible = false);
    });
  }

  void _handleKey(KeyEvent event, int totalSlides) {
    if (event is! KeyDownEvent) return;
    final ctrl = ref.read(presentControllerProvider.notifier);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter) {
      ctrl.nextSlide(totalSlides);
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.backspace) {
      ctrl.previousSlide(totalSlides);
    } else if (key == LogicalKeyboardKey.escape) {
      _exitPresentation();
    } else if (key == LogicalKeyboardKey.keyB) {
      ctrl.toggleBlack();
    } else if (key == LogicalKeyboardKey.keyP) {
      ctrl.togglePen();
    } else if (key == LogicalKeyboardKey.keyL) {
      ctrl.toggleLaser();
    }
  }

  void _exitPresentation() {
    ref.read(presentControllerProvider.notifier).resetAll();
    context.go('/editor');
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final presentState = ref.watch(presentControllerProvider);
    final slides = presentation.slides;
    final totalSlides = slides.length;
    final idx = presentState.currentSlideIndex.clamp(0, totalSlides - 1);
    final currentSlide = totalSlides > 0 ? slides[idx] : null;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (e) => _handleKey(e, totalSlides),
      child: MouseRegion(
        onHover: (_) => _resetHideTimer(),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            onTapDown: (_) => _focusNode.requestFocus(),
            child: Stack(
              children: [
                // Slide canvas
                if (currentSlide != null)
                  Center(
                    child: _buildSlideCanvas(currentSlide),
                  ),

                // Black screen overlay
                if (presentState.isBlackScreen)
                  const Positioned.fill(
                    child: ColoredBox(color: Colors.black),
                  ),

                // Pen / laser layer
                if (!presentState.isBlackScreen)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: presentState.isPenMode ||
                              presentState.isHighlighterMode
                          ? HitTestBehavior.translucent
                          : HitTestBehavior.deferToChild,
                      onPanStart: (d) {
                        if (presentState.isPenMode ||
                            presentState.isHighlighterMode) {
                          setState(() => _currentStroke = [d.localPosition]);
                        }
                      },
                      onPanUpdate: (d) {
                        setState(() {
                          _pointerPosition = d.localPosition;
                          if (presentState.isPenMode ||
                              presentState.isHighlighterMode) {
                            _currentStroke.add(d.localPosition);
                          }
                        });
                      },
                      onPanEnd: (_) {
                        if (_currentStroke.isNotEmpty) {
                          setState(() {
                            _strokes.add(List.from(_currentStroke));
                            _currentStroke = [];
                          });
                        }
                      },
                      child: CustomPaint(
                        painter: _AnnotationPainter(
                          strokes: _strokes,
                          currentStroke: _currentStroke,
                          isPen: presentState.isPenMode,
                          isHighlighter: presentState.isHighlighterMode,
                          isLaser: presentState.isLaserMode,
                          laserPosition: presentState.isLaserMode
                              ? _pointerPosition
                              : null,
                        ),
                      ),
                    ),
                  ),

                // Laser dot tracker (no gesture needed, just track mouse)
                if (presentState.isLaserMode)
                  MouseRegion(
                    onHover: (e) {
                      setState(() => _pointerPosition = e.localPosition);
                    },
                    child: const SizedBox.expand(),
                  ),

                // Floating toolbar
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  bottom: _toolbarVisible ? 24 : -80,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _buildFloatingToolbar(
                      presentState,
                      idx,
                      totalSlides,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlideCanvas(Slide slide) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenH = constraints.maxHeight;
        final screenW = constraints.maxWidth;
        // 4:3 canvas
        double canvasW = screenH * (4 / 3);
        double canvasH = screenH;
        if (canvasW > screenW) {
          canvasW = screenW;
          canvasH = screenW * (3 / 4);
        }
        final scaleX = canvasW / 800;
        final scaleY = canvasH / 600;

        return SizedBox(
          width: canvasW,
          height: canvasH,
          child: ClipRect(
            child: Stack(
              children: [
                // White background
                Positioned.fill(
                  child: Container(color: Colors.white),
                ),
                // Elements
                ...slide.elements.map(
                  (el) => _buildElement(el, scaleX, scaleY),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildElement(SlideElement el, double scaleX, double scaleY) {
    Widget content;
    if (el.type == SlideElementType.text) {
      final displayText =
          el.text.isEmpty && el.isPlaceholder ? '' : el.text;
      content = Container(
        alignment: Alignment.topLeft,
        child: Text(
          displayText,
          style: TextStyle(
            fontFamily: el.fontFamily,
            fontSize: el.fontSize * scaleY,
            fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
            fontStyle: el.isItalic ? FontStyle.italic : FontStyle.normal,
            decoration: TextDecoration.combine([
              if (el.isUnderline) TextDecoration.underline,
              if (el.isStrikethrough) TextDecoration.lineThrough,
            ]),
            color: el.fontColor,
            letterSpacing: el.letterSpacing,
            height: el.lineSpacing,
            shadows: el.hasShadow
                ? [
                    const Shadow(
                      offset: Offset(1, 1),
                      blurRadius: 2,
                      color: Colors.black45,
                    )
                  ]
                : null,
          ),
          textAlign: el.alignment,
        ),
      );
    } else {
      // Shape / unknown — colored container
      content = Container(
        decoration: BoxDecoration(
          color: Colors.blueGrey.shade200,
          borderRadius: BorderRadius.circular(4 * scaleX),
        ),
      );
    }

    return Positioned(
      left: el.x * scaleX,
      top: el.y * scaleY,
      width: el.width * scaleX,
      height: el.height * scaleY,
      child: el.rotation != 0
          ? Transform.rotate(
              angle: el.rotation * (3.141592653589793 / 180),
              child: content,
            )
          : content,
    );
  }

  Widget _buildFloatingToolbar(
      PresentState s, int idx, int totalSlides) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xCC000000),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toolBtn(Icons.skip_previous, 'Prev', () {
            ref.read(presentControllerProvider.notifier).previousSlide(totalSlides);
          }),
          const SizedBox(width: 8),
          Text(
            '${idx + 1} / $totalSlides',
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Segoe UI',
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 8),
          _toolBtn(Icons.skip_next, 'Next', () {
            ref.read(presentControllerProvider.notifier).nextSlide(totalSlides);
          }),
          const SizedBox(width: 16),
          _toolToggleBtn(
            Icons.edit,
            'Pen',
            s.isPenMode,
            () => ref.read(presentControllerProvider.notifier).togglePen(),
          ),
          const SizedBox(width: 4),
          _toolToggleBtn(
            Icons.highlight,
            'Highlighter',
            s.isHighlighterMode,
            () => ref.read(presentControllerProvider.notifier).toggleHighlighter(),
          ),
          const SizedBox(width: 4),
          _toolToggleBtn(
            Icons.gps_fixed,
            'Laser',
            s.isLaserMode,
            () => ref.read(presentControllerProvider.notifier).toggleLaser(),
          ),
          const SizedBox(width: 4),
          _toolBtn(Icons.auto_fix_high, 'Eraser', () {
            setState(() => _strokes.clear());
          }),
          const SizedBox(width: 16),
          _toolToggleBtn(
            Icons.rectangle,
            'Black',
            s.isBlackScreen,
            () => ref.read(presentControllerProvider.notifier).toggleBlack(),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: _exitPresentation,
            style: TextButton.styleFrom(
              foregroundColor: Colors.redAccent,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            child: const Text(
              'End Show',
              style: TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _toolToggleBtn(
      IconData icon, String tooltip, bool active, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active ? Colors.white24 : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(icon, color: active ? Colors.amber : Colors.white, size: 20),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Annotation painter
// ---------------------------------------------------------------------------

class _AnnotationPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final bool isPen;
  final bool isHighlighter;
  final bool isLaser;
  final Offset? laserPosition;

  _AnnotationPainter({
    required this.strokes,
    required this.currentStroke,
    required this.isPen,
    required this.isHighlighter,
    required this.isLaser,
    this.laserPosition,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final penPaint = Paint()
      ..color = const Color(0xFFE53935)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final highlighterPaint = Paint()
      ..color = const Color(0xAAFFEB3B)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final activePaint = isPen ? penPaint : highlighterPaint;

    for (final stroke in strokes) {
      _drawStroke(canvas, stroke, activePaint);
    }
    if (currentStroke.isNotEmpty) {
      _drawStroke(canvas, currentStroke, activePaint);
    }

    if (isLaser && laserPosition != null) {
      final laserPaint = Paint()
        ..color = const Color(0xCCFF1744)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(laserPosition!, 10, laserPaint);
      final dotPaint = Paint()..color = const Color(0xFFFF1744);
      canvas.drawCircle(laserPosition!, 4, dotPaint);
    }
  }

  void _drawStroke(Canvas canvas, List<Offset> pts, Paint paint) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_AnnotationPainter old) => true;
}
