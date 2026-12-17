import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/animation_effect.dart';
import '../data/models/slide_element.dart';

/// Main editing surfaces available from the View ribbon.
enum EditorViewMode {
  normal,
  outline,
  slideSorter,
  notesPage,
  reading,
  slideMaster,
  handoutMaster,
  notesMaster,
}

/// How slides are rendered in the editor workspace.
enum SlideDisplayMode { color, grayscale, pureBlackAndWhite }

class EditorState {
  final int currentSlideIndex;
  final String? selectedElementId;
  // Preserved across ribbon focus changes â€” buttons use this
  final String? lastSelectedElementId;
  final double zoomPercent;
  final bool isFitToWindow;

  /// Actual zoom achieved by Fit to Window. Reported by the canvas so the
  /// status bar can show a truthful percentage instead of the stale manual
  /// zoom value.
  final double fitZoomPercent;
  final String activeLeftTab; // 'Slides' or 'Outline'
  final bool isFormatTextPaneOpen;
  final bool isSelectionPaneOpen;
  final bool isAnimationPaneOpen;
  final bool isThesaurusPaneOpen;

  /// Active View-tab surface (Normal, Outline, Sorter, Notes, Masters...).
  final EditorViewMode viewMode;
  final bool hasSelectedViewMode;

  /// Optional editing aids shown on the canvas.
  final bool showRuler;
  final bool showGuides;

  /// Color viewing mode used by View > Color/Grayscale.
  final SlideDisplayMode displayMode;
  final bool hasSelectedDisplayMode;

  /// Comments pane visibility and the comment highlighted in it.
  final bool isCommentsPaneOpen;
  final String? selectedCommentId;

  /// Animation selected in the Animation Pane / Animations ribbon.
  final String? selectedAnimationId;

  /// Animations copied by the Animation Painter. The next object click applies
  /// them and clears this list.
  final List<AnimationEffect> animationPainterEffects;

  // Shape drawing mode (if user selected a shape to draw)
  final String? activeDrawingShape;
  // Clipboard for cut/copy/paste. The id is kept for the desktop ribbon;
  // the snapshot lets touch users paste across slides and after a cut, when
  // the original element no longer exists in the deck.
  final String? clipboardElementId;
  final SlideElement? clipboardElement;

  const EditorState({
    this.currentSlideIndex = 0,
    this.selectedElementId,
    this.lastSelectedElementId,
    this.zoomPercent = 100.0,
    this.isFitToWindow = false,
    this.fitZoomPercent = 100.0,
    this.activeLeftTab = 'Slides',
    this.isFormatTextPaneOpen = false,
    this.isSelectionPaneOpen = false,
    this.isAnimationPaneOpen = false,
    this.isThesaurusPaneOpen = false,
    this.viewMode = EditorViewMode.normal,
    this.hasSelectedViewMode = false,
    this.showRuler = false,
    this.showGuides = false,
    this.displayMode = SlideDisplayMode.color,
    this.hasSelectedDisplayMode = false,
    this.isCommentsPaneOpen = false,
    this.selectedCommentId,
    this.selectedAnimationId,
    this.animationPainterEffects = const [],
    this.activeDrawingShape,
    this.clipboardElementId,
    this.clipboardElement,
  });

  bool get isAnimationPainterActive => animationPainterEffects.isNotEmpty;

  EditorState copyWith({
    int? currentSlideIndex,
    String? selectedElementId,
    bool clearSelectedElement = false,
    String? lastSelectedElementId,
    bool clearLastSelected = false,
    double? zoomPercent,
    bool? isFitToWindow,
    double? fitZoomPercent,
    String? activeLeftTab,
    bool? isFormatTextPaneOpen,
    bool? isSelectionPaneOpen,
    bool? isAnimationPaneOpen,
    bool? isThesaurusPaneOpen,
    EditorViewMode? viewMode,
    bool? hasSelectedViewMode,
    bool? showRuler,
    bool? showGuides,
    SlideDisplayMode? displayMode,
    bool? hasSelectedDisplayMode,
    bool? isCommentsPaneOpen,
    String? selectedCommentId,
    bool clearSelectedComment = false,
    String? selectedAnimationId,
    bool clearSelectedAnimation = false,
    List<AnimationEffect>? animationPainterEffects,
    bool clearAnimationPainter = false,
    String? activeDrawingShape,
    bool clearActiveDrawingShape = false,
    String? clipboardElementId,
    SlideElement? clipboardElement,
    bool clearClipboard = false,
  }) {
    return EditorState(
      currentSlideIndex: currentSlideIndex ?? this.currentSlideIndex,
      selectedElementId: clearSelectedElement
          ? null
          : (selectedElementId ?? this.selectedElementId),
      lastSelectedElementId: clearLastSelected
          ? null
          : (lastSelectedElementId ?? this.lastSelectedElementId),
      zoomPercent: zoomPercent ?? this.zoomPercent,
      isFitToWindow: isFitToWindow ?? this.isFitToWindow,
      fitZoomPercent: fitZoomPercent ?? this.fitZoomPercent,
      activeLeftTab: activeLeftTab ?? this.activeLeftTab,
      isFormatTextPaneOpen: isFormatTextPaneOpen ?? this.isFormatTextPaneOpen,
      isSelectionPaneOpen: isSelectionPaneOpen ?? this.isSelectionPaneOpen,
      isAnimationPaneOpen: isAnimationPaneOpen ?? this.isAnimationPaneOpen,
      isThesaurusPaneOpen: isThesaurusPaneOpen ?? this.isThesaurusPaneOpen,
      viewMode: viewMode ?? this.viewMode,
      hasSelectedViewMode: hasSelectedViewMode ?? this.hasSelectedViewMode,
      showRuler: showRuler ?? this.showRuler,
      showGuides: showGuides ?? this.showGuides,
      displayMode: displayMode ?? this.displayMode,
      hasSelectedDisplayMode:
          hasSelectedDisplayMode ?? this.hasSelectedDisplayMode,
      isCommentsPaneOpen: isCommentsPaneOpen ?? this.isCommentsPaneOpen,
      selectedCommentId: clearSelectedComment
          ? null
          : (selectedCommentId ?? this.selectedCommentId),
      selectedAnimationId: clearSelectedAnimation
          ? null
          : (selectedAnimationId ?? this.selectedAnimationId),
      animationPainterEffects: clearAnimationPainter
          ? const []
          : (animationPainterEffects ?? this.animationPainterEffects),
      activeDrawingShape: clearActiveDrawingShape
          ? null
          : (activeDrawingShape ?? this.activeDrawingShape),
      clipboardElementId: clearClipboard
          ? null
          : (clipboardElementId ?? this.clipboardElementId),
      clipboardElement: clearClipboard
          ? null
          : (clipboardElement ?? this.clipboardElement),
    );
  }
}

class EditorController extends Notifier<EditorState> {
  @override
  EditorState build() => const EditorState();

  void selectSlide(int index) {
    state = state.copyWith(
      currentSlideIndex: index,
      clearSelectedElement: true,
      clearSelectedAnimation: true,
      // Keep lastSelectedElementId so ribbon stays enabled across slide switches
    );
  }

  void selectElement(String? id) {
    if (id == null) {
      // Don't clear lastSelectedElementId â€” ribbon should stay enabled
      state = state.copyWith(
        clearSelectedElement: true,
        clearSelectedAnimation: true,
      );
    } else {
      state = state.copyWith(
        selectedElementId: id,
        lastSelectedElementId: id,
        clearSelectedAnimation: true,
        isFormatTextPaneOpen: true,
      );
    }
  }

  void selectAnimation(String animationId, String elementId) {
    state = state.copyWith(
      selectedElementId: elementId,
      lastSelectedElementId: elementId,
      selectedAnimationId: animationId,
      isAnimationPaneOpen: true,
    );
  }

  void toggleAnimationPane([bool? open]) {
    state = state.copyWith(
      isAnimationPaneOpen: open ?? !state.isAnimationPaneOpen,
    );
  }

  void clearAnimationSelection() {
    state = state.copyWith(clearSelectedAnimation: true);
  }

  void setAnimationPainter(List<AnimationEffect> effects) {
    state = state.copyWith(animationPainterEffects: effects);
  }

  void clearAnimationPainter() {
    state = state.copyWith(clearAnimationPainter: true);
  }

  void setZoom(double zoom) {
    state = state.copyWith(
      zoomPercent: zoom.clamp(20.0, 200.0),
      isFitToWindow: false,
    );
  }

  void setFitToWindow() {
    state = state.copyWith(isFitToWindow: true);
  }

  /// Called by the canvas when the fitted scale changes (for example after a
  /// window resize). Kept separate from [setZoom] so it cannot leave Fit mode.
  void setFitZoomPercent(double percent) {
    final rounded = percent.clamp(20.0, 200.0).roundToDouble();
    if ((state.fitZoomPercent - rounded).abs() < 0.5) return;
    state = state.copyWith(fitZoomPercent: rounded);
  }

  void setLeftTab(String tab) {
    state = state.copyWith(activeLeftTab: tab);
  }

  void setViewMode(EditorViewMode mode) {
    state = state.copyWith(
      viewMode: mode,
      hasSelectedViewMode: true,
      activeLeftTab: mode == EditorViewMode.outline ? 'Outline' : 'Slides',
    );
  }

  void toggleRuler([bool? visible]) {
    state = state.copyWith(showRuler: visible ?? !state.showRuler);
  }

  void toggleGuides([bool? visible]) {
    state = state.copyWith(showGuides: visible ?? !state.showGuides);
  }

  void setDisplayMode(SlideDisplayMode mode) {
    state = state.copyWith(displayMode: mode, hasSelectedDisplayMode: true);
  }

  void toggleCommentsPane([bool? open]) {
    state = state.copyWith(
      isCommentsPaneOpen: open ?? !state.isCommentsPaneOpen,
    );
  }

  void selectComment(String? commentId) {
    if (commentId == null) {
      state = state.copyWith(clearSelectedComment: true);
    } else {
      state = state.copyWith(
        selectedCommentId: commentId,
        isCommentsPaneOpen: true,
      );
    }
  }

  void toggleFormatTextPane([bool? open]) {
    state = state.copyWith(
      isFormatTextPaneOpen: open ?? !state.isFormatTextPaneOpen,
    );
  }

  void toggleSelectionPane([bool? open]) {
    state = state.copyWith(
      isSelectionPaneOpen: open ?? !state.isSelectionPaneOpen,
    );
  }

  void toggleThesaurusPane([bool? open]) {
    state = state.copyWith(
      isThesaurusPaneOpen: open ?? !state.isThesaurusPaneOpen,
    );
  }

  void setActiveDrawingShape(String? shape) {
    if (shape == null) {
      state = state.copyWith(clearActiveDrawingShape: true);
    } else {
      state = state.copyWith(activeDrawingShape: shape);
    }
  }

  void setClipboard(String? elementId, {SlideElement? element}) {
    state = state.copyWith(
      clipboardElementId: elementId,
      clipboardElement: element,
      clearClipboard: elementId == null && element == null,
    );
  }

  void clearClipboard() {
    state = state.copyWith(clearClipboard: true);
  }

  /// Reset transient state when opening/loading a different presentation.
  void resetForLoadedPresentation() {
    state = EditorState(
      zoomPercent: state.zoomPercent,
      isFitToWindow: state.isFitToWindow,
      fitZoomPercent: state.fitZoomPercent,
      showRuler: state.showRuler,
      showGuides: state.showGuides,
      displayMode: state.displayMode,
      hasSelectedDisplayMode: state.hasSelectedDisplayMode,
    );
  }
}

final editorControllerProvider =
    NotifierProvider<EditorController, EditorState>(EditorController.new);
