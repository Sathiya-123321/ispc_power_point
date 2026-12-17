import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/responsive/app_layout.dart';
import '../../data/models/ink_stroke.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';
import '../../state/ink_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/present_controller.dart';
import '../../state/settings_controller.dart';
import '../editor/canvas/ink_overlay.dart';
import '../editor/canvas/slide_preview.dart';
import 'animated_slide_view.dart';
import 'slide_transition_view.dart';

/// Full-screen presentation view.
class PresentModeScreen extends ConsumerStatefulWidget {
  final int initialSlideIndex;
  final List<int>? customSlideIndices;
  const PresentModeScreen({
    super.key,
    this.initialSlideIndex = 0,
    this.customSlideIndices,
  });

  @override
  ConsumerState<PresentModeScreen> createState() => _PresentModeScreenState();
}

class _PresentModeScreenState extends ConsumerState<PresentModeScreen> {
  // Pen / annotation state. Completed strokes are stored on the slide by the
  // presentation controller; only the in-progress stroke is transient.
  List<Offset> _currentStroke = [];
  Offset? _pointerPosition;

  // Toolbar auto-hide
  bool _toolbarVisible = true;
  Timer? _hideTimer;

  // Slide transition playback and auto-advance
  Timer? _advanceTimer;
  String? _visibleSlideId;
  bool _animationsFinishedForSlide = true;

  // Shared animation playback engine for the visible slide.
  final GlobalKey<AnimatedSlideViewState> _animationsKey =
      GlobalKey<AnimatedSlideViewState>();

  // Render box of the 800 x 600 slide surface, used to translate taps into
  // slide coordinates for object actions, hyperlinks and zoom targets.
  final GlobalKey _slideBoxKey = GlobalKey();

  bool _presenterViewOpen = false;
  bool _windowedShow = false;

  // Focus node for keyboard
  final FocusNode _focusNode = FocusNode();
  List<int> get _visibleSlideIndices {
    final slides = ref.read(presentationControllerProvider).slides;
    final custom = ref.read(presentControllerProvider).customSlideIndices;
    final indices = <int>[];
    for (var index = 0; index < slides.length; index++) {
      if (slides[index].isHidden) continue;
      if (custom != null && !custom.contains(index)) continue;
      indices.add(index);
    }
    return indices;
  }

  @override
  void initState() {
    super.initState();
    if (isMobilePlatform) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = ref.read(presentControllerProvider.notifier);
      controller.resetAll();
      final presentation = ref.read(presentationControllerProvider);
      final totalSlides = presentation.slides.length;
      final custom = widget.customSlideIndices
          ?.where((i) => i >= 0 && i < totalSlides)
          .toList();
      controller.setCustomSlideIndices(
        custom != null && custom.isNotEmpty ? custom : null,
      );

      final visible = _visibleSlideIndices;
      var startIndex = totalSlides == 0
          ? 0
          : widget.initialSlideIndex.clamp(0, totalSlides - 1).toInt();
      if (visible.isNotEmpty && !visible.contains(startIndex)) {
        startIndex = visible.first;
      }
      controller.goToSlide(startIndex);
      final settings = ref.read(settingsControllerProvider);
      setState(() => _presenterViewOpen = settings.slideShowPresenterView);
      _applyDisplaySettings(settings);
    });
    _resetHideTimer();
  }

  /// Moves the show to the selected monitor before going full screen and
  /// applies the chosen window size for windowed shows.
  Future<void> _applyDisplaySettings(SettingsState settings) async {
    if (isMobilePlatform) {
      // Phones are always a single, full-screen display.
      _windowedShow = false;
      return;
    }
    final fullScreen =
        settings.slideShowType != SlideShowType.browsedByIndividual;
    _windowedShow = !fullScreen;
    try {
      if (settings.slideShowMonitor != 'Automatic') {
        final displays = await screenRetriever.getAllDisplays();
        if (displays.isNotEmpty) {
          final target = displays.firstWhere(
            (display) => display.id == settings.slideShowMonitor,
            orElse: () => displays.first,
          );
          final position = target.visiblePosition;
          if (position != null) {
            await windowManager.setPosition(position);
          }
        }
      }
      if (!fullScreen) {
        final size = _resolutionSize(settings.slideShowResolution);
        if (size != null) {
          // The editor enforces a 1366x768 minimum; allow the smaller show
          // resolutions while the windowed show is running.
          await windowManager.setMinimumSize(const Size(320, 240));
          await windowManager.setSize(size);
          await windowManager.center();
        }
      }
    } catch (_) {
      // Monitor information is best-effort; presenting still works on the
      // current display when it is unavailable.
    }
    if (!mounted) return;
    try {
      await windowManager.setFullScreen(fullScreen);
    } catch (_) {}
  }

  Size? _resolutionSize(String resolution) {
    final match = RegExp(r'^(\d+)x(\d+)$').firstMatch(resolution);
    if (match == null) return null;
    final width = int.tryParse(match.group(1) ?? '');
    final height = int.tryParse(match.group(2) ?? '');
    if (width == null || height == null) return null;
    return Size(width.toDouble(), height.toDouble());
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _advanceTimer?.cancel();
    _focusNode.dispose();
    if (isMobilePlatform) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else if (_windowedShow) {
      windowManager.setFullScreen(false);
      windowManager.setMinimumSize(const Size(1366, 768));
      windowManager.setSize(const Size(1366, 768));
    } else {
      windowManager.setFullScreen(false);
    }
    super.dispose();
  }

  void _resetHideTimer() {
    _hideTimer?.cancel();
    if (!_toolbarVisible) setState(() => _toolbarVisible = true);
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toolbarVisible = false);
    });
  }

  /// Plays the active slide's transition sound and (re)starts auto-advance.
  ///
  /// Called after every frame with the visible slide; cheap because it does
  /// nothing unless the slide actually changed.
  void _syncSlideState(Slide slide, int totalSlides) {
    if (_visibleSlideId == slide.id) return;

    final changed = _visibleSlideId != null;
    _visibleSlideId = slide.id;

    if (changed) {
      _currentStroke = [];
      _playTransitionSound(slide.transition.sound);
    }

    _advanceTimer?.cancel();
    final showAnimation = ref
        .read(settingsControllerProvider)
        .slideShowAnimation;
    _animationsFinishedForSlide = !showAnimation || slide.animations.isEmpty;
    if (_animationsFinishedForSlide) {
      _scheduleAutoAdvance(slide, totalSlides);
    }
  }

  void _scheduleAutoAdvance(Slide slide, int totalSlides) {
    _advanceTimer?.cancel();
    if (!_animationsFinishedForSlide) return;
    final settings = ref.read(settingsControllerProvider);
    final int advanceMs;
    if (settings.slideShowUseTimings &&
        slide.rehearsedDurationMs != null &&
        slide.rehearsedDurationMs! > 0) {
      advanceMs = slide.rehearsedDurationMs!;
    } else {
      final transition = slide.transition;
      if (!transition.advanceAfter || transition.advanceAfterMs <= 0) return;
      advanceMs = transition.advanceAfterMs;
    }

    _advanceTimer = Timer(Duration(milliseconds: advanceMs), () {
      if (!mounted) return;
      final present = ref.read(presentControllerProvider);
      final visible = _visibleSlideIndices;
      if (visible.isEmpty) return;
      final current = present.currentSlideIndex;
      final currentPos = visible.indexOf(current);
      if (currentPos < visible.length - 1) {
        ref
            .read(presentControllerProvider.notifier)
            .nextSlide(totalSlides, visibleIndices: visible);
      } else if (settings.slideShowLoop ||
          settings.slideShowType == SlideShowType.browsedAtKiosk) {
        ref.read(presentControllerProvider.notifier).goToSlide(visible.first);
      }
    });
  }

  void _onAnimationsFinished(Slide slide, int totalSlides) {
    if (_visibleSlideId != slide.id) return;
    _animationsFinishedForSlide = true;
    _scheduleAutoAdvance(slide, totalSlides);
  }

  /// Sends the click to the animation engine first, then to interactive
  /// objects, and finally to slide navigation.
  void _handleTapUp(
    TapUpDetails details,
    PresentState state,
    Slide? slide,
    int totalSlides,
  ) {
    // Annotation tools consume clicks while active.
    if (state.isPenMode || state.isHighlighterMode || state.isLaserMode) {
      return;
    }
    if (slide == null) return;

    // On touch screens the floating toolbar auto-hides; the first tap brings
    // it back instead of advancing so presentation controls stay reachable.
    if (!_toolbarVisible) {
      _resetHideTimer();
      return;
    }
    _resetHideTimer();

    final slideBox =
        _slideBoxKey.currentContext?.findRenderObject() as RenderBox?;
    if (slideBox == null || !slideBox.hasSize) return;
    final local = slideBox.globalToLocal(details.globalPosition);
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx > slideBox.size.width ||
        local.dy > slideBox.size.height) {
      return;
    }

    final animationState = _animationsKey.currentState;
    if (animationState != null && animationState.triggerAt(local)) {
      return;
    }

    // Objects with a hyperlink, action or slide-zoom target run that action
    // instead of advancing the deck.
    final interactive = _interactiveElementAt(local, slide);
    if (interactive != null) {
      _runElementAction(interactive, state.currentSlideIndex, totalSlides);
      return;
    }

    if (animationState?.advance() ?? false) return;
    if (slide.transition.advanceOnClick) {
      ref
          .read(presentControllerProvider.notifier)
          .nextSlide(totalSlides, visibleIndices: _visibleSlideIndices);
    }
  }

  SlideElement? _interactiveElementAt(Offset point, Slide slide) {
    for (final element in slide.elements.reversed) {
      if (point.dx < element.x ||
          point.dx > element.x + element.width ||
          point.dy < element.y ||
          point.dy > element.y + element.height) {
        continue;
      }
      final hasZoom =
          element.type == SlideElementType.zoom && element.zoomTargetSlide >= 0;
      if (hasZoom ||
          element.linkUrl.isNotEmpty ||
          element.mediaPath.isNotEmpty ||
          element.actionType.isNotEmpty) {
        return element;
      }
    }
    return null;
  }

  void _runElementAction(
    SlideElement element,
    int currentIndex,
    int totalSlides,
  ) {
    if (element.type == SlideElementType.zoom &&
        element.zoomTargetSlide >= 0 &&
        element.zoomTargetSlide < totalSlides) {
      ref
          .read(presentControllerProvider.notifier)
          .goToSlide(element.zoomTargetSlide);
      return;
    }

    final target = element.linkUrl.isNotEmpty
        ? element.linkUrl
        : element.mediaPath;
    if (target.isNotEmpty) {
      _openExternalTarget(target);
      return;
    }

    final controller = ref.read(presentControllerProvider.notifier);
    final action = element.actionType;
    if (action.startsWith('slide:')) {
      final target = int.tryParse(action.substring('slide:'.length));
      if (target != null && target >= 0 && target < totalSlides) {
        controller.goToSlide(target);
      }
      return;
    }
    if (action.startsWith('url:')) {
      final url = action.substring('url:'.length).trim();
      if (url.isNotEmpty) {
        _openExternalTarget(url);
      }
      return;
    }
    switch (action) {
      case 'next':
        controller.nextSlide(totalSlides, visibleIndices: _visibleSlideIndices);
      case 'previous':
        controller.previousSlide(
          totalSlides,
          visibleIndices: _visibleSlideIndices,
        );
      case 'first':
        final visible = _visibleSlideIndices;
        if (visible.isNotEmpty) controller.goToSlide(visible.first);
      case 'last':
        final visible = _visibleSlideIndices;
        if (visible.isNotEmpty) controller.goToSlide(visible.last);
      case 'end':
        _exitPresentation();
      case 'none':
        break;
    }
  }

  Future<void> _openExternalTarget(String target) async {
    final uri = target.startsWith('http://') || target.startsWith('https://')
        ? Uri.parse(target)
        : Uri.file(target);
    try {
      if (!await canLaunchUrl(uri)) {
        _showLaunchError(target);
        return;
      }
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) _showLaunchError(target);
    } catch (_) {
      _showLaunchError(target);
    }
  }

  void _showLaunchError(String target) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cannot open $target on this device'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _playTransitionSound(String sound) {
    switch (sound) {
      case 'Click':
        SystemSound.play(SystemSoundType.click);
      case 'Alert':
        SystemSound.play(SystemSoundType.alert);
    }
  }

  void _handleKey(KeyEvent event, int totalSlides) {
    if (event is! KeyDownEvent) return;
    final ctrl = ref.read(presentControllerProvider.notifier);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.pageDown) {
      if (!(_animationsKey.currentState?.advance() ?? false)) {
        ctrl.nextSlide(totalSlides, visibleIndices: _visibleSlideIndices);
      }
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.pageUp) {
      ctrl.previousSlide(totalSlides, visibleIndices: _visibleSlideIndices);
    } else if (key == LogicalKeyboardKey.escape) {
      _exitPresentation();
    } else if (key == LogicalKeyboardKey.keyB ||
        key == LogicalKeyboardKey.period) {
      ctrl.toggleBlack();
    } else if (key == LogicalKeyboardKey.keyW ||
        key == LogicalKeyboardKey.comma) {
      ctrl.toggleWhite();
    } else if (key == LogicalKeyboardKey.keyP) {
      ctrl.togglePen();
    } else if (key == LogicalKeyboardKey.keyL) {
      ctrl.toggleLaser();
    } else if (key == LogicalKeyboardKey.keyH) {
      ctrl.toggleHighlighter();
    } else if (key == LogicalKeyboardKey.keyE) {
      _clearInk();
    }
  }

  void _clearInk() {
    final index = ref.read(presentControllerProvider).currentSlideIndex;
    ref.read(presentationControllerProvider.notifier).clearInkStrokes(index);
    setState(() => _currentStroke = []);
  }

  /// Converts the in-progress screen stroke to slide coordinates and attaches
  /// it to the current slide so Review â†’ Hide Ink can show/hide it later.
  void _finishStroke(bool highlighter) {
    final points = _currentStroke;
    if (points.length < 2) {
      if (mounted) setState(() => _currentStroke = []);
      return;
    }
    final box = _slideBoxKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      if (mounted) setState(() => _currentStroke = []);
      return;
    }
    final slidePoints = points
        .map(box.globalToLocal)
        .map(
          (point) => Offset(
            point.dx.clamp(0.0, box.size.width).toDouble(),
            point.dy.clamp(0.0, box.size.height).toDouble(),
          ),
        )
        .toList();
    final index = ref.read(presentControllerProvider).currentSlideIndex;
    ref
        .read(presentationControllerProvider.notifier)
        .addInkStroke(
          index,
          InkStroke(
            points: slidePoints,
            color: highlighter ? 0xAAFFEB3B : 0xFFE53935,
            width: highlighter ? 12 : 2.5,
            isHighlighter: highlighter,
          ),
        );
    if (mounted) setState(() => _currentStroke = []);
  }

  void _exitPresentation() {
    final controller = ref.read(presentControllerProvider.notifier);
    controller.resetAll();
    final totalSlides = ref.read(presentationControllerProvider).slides.length;
    final startIndex = totalSlides == 0
        ? 0
        : widget.initialSlideIndex.clamp(0, totalSlides - 1).toInt();
    controller.goToSlide(startIndex);
    context.go('/editor');
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final presentState = ref.watch(presentControllerProvider);
    final slides = presentation.slides;
    final totalSlides = slides.length;
    final idx = totalSlides == 0
        ? 0
        : presentState.currentSlideIndex.clamp(0, totalSlides - 1);
    final currentSlide = totalSlides > 0 && !slides[idx].isHidden
        ? slides[idx]
        : null;

    if (currentSlide != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncSlideState(currentSlide, totalSlides);
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _exitPresentation();
      },
      child: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (e) => _handleKey(e, totalSlides),
        child: MouseRegion(
          onHover: (_) => _resetHideTimer(),
          child: Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            onTapDown: (_) => _focusNode.requestFocus(),
            onTapUp: (details) =>
                _handleTapUp(details, presentState, currentSlide, totalSlides),
            child: Stack(
              children: [
                // Slide canvas (shared transition + animation playback)
                if (currentSlide != null)
                  Positioned.fill(
                    child: SlideTransitionView(
                      slideKey: currentSlide.id,
                      transition: currentSlide.transition,
                      child: _buildAnimatedSlide(
                        presentation,
                        currentSlide,
                        totalSlides,
                      ),
                    ),
                  ),

                if (currentSlide == null && totalSlides > 0)
                  const Positioned.fill(
                    child: Center(
                      child: Text(
                        'All slides are hidden. Unhide a slide to present.',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    ),
                  ),
                // Black / white screen overlay
                if (presentState.isBlackScreen)
                  const Positioned.fill(child: ColoredBox(color: Colors.black)),
                if (presentState.isWhiteScreen)
                  const Positioned.fill(child: ColoredBox(color: Colors.white)),

                // Pen / laser layer
                if (!presentState.isBlackScreen)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior:
                          presentState.isPenMode ||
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
                          _finishStroke(presentState.isHighlighterMode);
                        }
                      },
                      child: CustomPaint(
                        painter: _AnnotationPainter(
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

                if (_presenterViewOpen && currentSlide != null)
                  _buildPresenterPanel(presentation, currentSlide, slides),

                // Slide number indicator, shown with the toolbar.
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  top: _toolbarVisible
                      ? (useMobileLayout(context)
                            ? 12
                            : 20 + MediaQuery.paddingOf(context).top)
                      : -60,
                  right: useMobileLayout(context) ? 12 : 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x99000000),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${idx + 1} / $totalSlides',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Segoe UI',
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),

                // Floating toolbar
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  bottom: _toolbarVisible
                      ? 24 + MediaQuery.paddingOf(context).bottom
                      : -120,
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
      ),
    );
  }

  Widget _buildPresenterPanel(
    Presentation presentation,
    Slide current,
    List<Slide> slides,
  ) {
    final visible = _visibleSlideIndices;
    final currentPos = visible.indexOf(
      slides.indexWhere((slide) => slide.id == current.id),
    );
    final next = currentPos >= 0 && currentPos + 1 < visible.length
        ? slides[visible[currentPos + 1]]
        : null;
    final mobile = useMobileLayout(context);
    final panelHeight = math.min(
      300.0,
      MediaQuery.sizeOf(context).height * 0.42,
    );
    return Positioned(
      top: mobile ? null : 58,
      right: mobile ? 8 : 16,
      left: mobile ? 8 : null,
      bottom: mobile ? 88 : 96,
      width: mobile ? null : 286,
      height: mobile ? panelHeight : null,
      child: Material(
        color: const Color(0xEE1E1E1E),
        borderRadius: BorderRadius.circular(6),
        elevation: 12,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.present_to_all,
                    color: Colors.white70,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Presenter View',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Segoe UI',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _presenterViewOpen = false),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white70,
                      size: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Speaker Notes',
                style: TextStyle(
                  color: Colors.white54,
                  fontFamily: 'Segoe UI',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    current.notes.trim().isEmpty
                        ? 'No speaker notes for this slide.'
                        : current.notes,
                    style: TextStyle(
                      color: current.notes.trim().isEmpty
                          ? Colors.white38
                          : Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              if (next != null) ...[
                const Divider(color: Colors.white24, height: 12),
                const Text(
                  'Next Slide',
                  style: TextStyle(
                    color: Colors.white54,
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 90,
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 800,
                      height: 600,
                      child: SlidePreview(
                        presentation: presentation,
                        slide: next,
                        showPlaceholders: false,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedSlide(
    Presentation presentation,
    Slide slide,
    int totalSlides,
  ) {
    final settings = ref.read(settingsControllerProvider);
    final hideInk = ref.watch(hideInkProvider);
    final inkOverlay = (!hideInk && slide.inkStrokes.isNotEmpty)
        ? Positioned.fill(
            child: IgnorePointer(
              child: SlideInkOverlay(strokes: slide.inkStrokes),
            ),
          )
        : null;

    if (!settings.slideShowAnimation) {
      return Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            key: _slideBoxKey,
            width: 800,
            height: 600,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SlidePreview(
                  presentation: presentation,
                  slide: slide,
                  showPlaceholders: false,
                ),
                ?inkOverlay,
              ],
            ),
          ),
        ),
      );
    }
    return Center(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          key: _slideBoxKey,
          width: 800,
          height: 600,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSlideView(
                key: _animationsKey,
                presentation: presentation,
                slide: slide,
                autoStart: true,
                showPlaceholders: false,
                onFinished: () => _onAnimationsFinished(slide, totalSlides),
              ),
              ?inkOverlay,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingToolbar(PresentState s, int idx, int totalSlides) {
    final toolbar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xCC000000),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toolBtn(Icons.skip_previous, 'Prev', () {
            ref
                .read(presentControllerProvider.notifier)
                .previousSlide(
                  totalSlides,
                  visibleIndices: _visibleSlideIndices,
                );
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
            ref
                .read(presentControllerProvider.notifier)
                .nextSlide(totalSlides, visibleIndices: _visibleSlideIndices);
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
            () => ref
                .read(presentControllerProvider.notifier)
                .toggleHighlighter(),
          ),
          const SizedBox(width: 4),
          _toolToggleBtn(
            Icons.gps_fixed,
            'Laser',
            s.isLaserMode,
            () => ref.read(presentControllerProvider.notifier).toggleLaser(),
          ),
          const SizedBox(width: 4),
          _toolBtn(Icons.auto_fix_high, 'Eraser', _clearInk),
          const SizedBox(width: 4),
          _toolToggleBtn(
            Icons.present_to_all,
            'Presenter View',
            _presenterViewOpen,
            () => setState(() => _presenterViewOpen = !_presenterViewOpen),
          ),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            child: const Text(
              'End Show',
              style: TextStyle(fontFamily: 'Segoe UI', fontSize: 13),
            ),
          ),
        ],
      ),
    );

    if (!useMobileLayout(context)) return toolbar;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 16,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: toolbar,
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
    IconData icon,
    String tooltip,
    bool active,
    VoidCallback onTap,
  ) {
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
          child: Icon(
            icon,
            color: active ? Colors.amber : Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Annotation painter
// ---------------------------------------------------------------------------

class _AnnotationPainter extends CustomPainter {
  final List<Offset> currentStroke;
  final bool isPen;
  final bool isHighlighter;
  final bool isLaser;
  final Offset? laserPosition;

  _AnnotationPainter({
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

