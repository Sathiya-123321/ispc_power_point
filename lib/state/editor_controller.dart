import 'package:flutter_riverpod/flutter_riverpod.dart';

class EditorState {
  final int currentSlideIndex;
  final String? selectedElementId;
  final double zoomPercent;
  final String activeLeftTab; // 'Slides' or 'Outline'
  final bool isFormatTextPaneOpen;

  const EditorState({
    this.currentSlideIndex = 0,
    this.selectedElementId,
    this.zoomPercent = 70.0,
    this.activeLeftTab = 'Slides',
    this.isFormatTextPaneOpen = false,
  });

  EditorState copyWith({
    int? currentSlideIndex,
    String? selectedElementId,
    bool clearSelectedElement = false,
    double? zoomPercent,
    String? activeLeftTab,
    bool? isFormatTextPaneOpen,
  }) {
    return EditorState(
      currentSlideIndex: currentSlideIndex ?? this.currentSlideIndex,
      selectedElementId: clearSelectedElement
          ? null
          : (selectedElementId ?? this.selectedElementId),
      zoomPercent: zoomPercent ?? this.zoomPercent,
      activeLeftTab: activeLeftTab ?? this.activeLeftTab,
      isFormatTextPaneOpen: isFormatTextPaneOpen ?? this.isFormatTextPaneOpen,
    );
  }
}

class EditorController extends Notifier<EditorState> {
  @override
  EditorState build() => const EditorState();

  void selectSlide(int index) {
    state = state.copyWith(currentSlideIndex: index, clearSelectedElement: true);
  }

  void selectElement(String? id) {
    if (id == null) {
      state = state.copyWith(clearSelectedElement: true);
    } else {
      state = state.copyWith(selectedElementId: id, isFormatTextPaneOpen: true);
    }
  }

  void setZoom(double zoom) {
    state = state.copyWith(zoomPercent: zoom.clamp(20.0, 200.0));
  }

  void setLeftTab(String tab) {
    state = state.copyWith(activeLeftTab: tab);
  }

  void toggleFormatTextPane([bool? open]) {
    state = state.copyWith(isFormatTextPaneOpen: open ?? !state.isFormatTextPaneOpen);
  }
}

final editorControllerProvider =
    NotifierProvider<EditorController, EditorState>(EditorController.new);
