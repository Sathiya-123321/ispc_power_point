import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State for the presentation / rehearse playback controller.
class PresentState {
  final int currentSlideIndex;
  final bool isBlackScreen;
  final bool isWhiteScreen;
  final bool isPenMode;
  final bool isLaserMode;
  final bool isHighlighterMode;
  final int elapsedSeconds;
  final List<int> slideTimings;
  final List<int>? customSlideIndices;

  const PresentState({
    this.currentSlideIndex = 0,
    this.isBlackScreen = false,
    this.isWhiteScreen = false,
    this.isPenMode = false,
    this.isLaserMode = false,
    this.isHighlighterMode = false,
    this.elapsedSeconds = 0,
    this.slideTimings = const [],
    this.customSlideIndices,
  });

  PresentState copyWith({
    int? currentSlideIndex,
    bool? isBlackScreen,
    bool? isWhiteScreen,
    bool? isPenMode,
    bool? isLaserMode,
    bool? isHighlighterMode,
    int? elapsedSeconds,
    List<int>? slideTimings,
    List<int>? customSlideIndices,
    bool clearCustomSlideIndices = false,
  }) {
    return PresentState(
      currentSlideIndex: currentSlideIndex ?? this.currentSlideIndex,
      isBlackScreen: isBlackScreen ?? this.isBlackScreen,
      isWhiteScreen: isWhiteScreen ?? this.isWhiteScreen,
      isPenMode: isPenMode ?? this.isPenMode,
      isLaserMode: isLaserMode ?? this.isLaserMode,
      isHighlighterMode: isHighlighterMode ?? this.isHighlighterMode,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      slideTimings: slideTimings ?? this.slideTimings,
      customSlideIndices: clearCustomSlideIndices
          ? null
          : customSlideIndices ?? this.customSlideIndices,
    );
  }
}

class PresentController extends Notifier<PresentState> {
  @override
  PresentState build() => const PresentState();

  void nextSlide(int totalSlides, {List<int>? visibleIndices}) {
    if (visibleIndices != null) {
      for (final index in visibleIndices) {
        if (index > state.currentSlideIndex) {
          state = state.copyWith(
            currentSlideIndex: index,
            isBlackScreen: false,
            isWhiteScreen: false,
          );
          return;
        }
      }
      return;
    }
    if (state.currentSlideIndex < totalSlides - 1) {
      state = state.copyWith(
        currentSlideIndex: state.currentSlideIndex + 1,
        isBlackScreen: false,
        isWhiteScreen: false,
      );
    }
  }

  void previousSlide(int totalSlides, {List<int>? visibleIndices}) {
    if (visibleIndices != null) {
      for (final index in visibleIndices.reversed) {
        if (index < state.currentSlideIndex) {
          state = state.copyWith(
            currentSlideIndex: index,
            isBlackScreen: false,
            isWhiteScreen: false,
          );
          return;
        }
      }
      return;
    }
    if (state.currentSlideIndex > 0) {
      state = state.copyWith(
        currentSlideIndex: state.currentSlideIndex - 1,
        isBlackScreen: false,
        isWhiteScreen: false,
      );
    }
  }

  void goToSlide(int index) {
    state = state.copyWith(
      currentSlideIndex: index,
      isBlackScreen: false,
      isWhiteScreen: false,
    );
  }

  void toggleBlack() {
    state = state.copyWith(
      isBlackScreen: !state.isBlackScreen,
      isWhiteScreen: false,
    );
  }

  void toggleWhite() {
    state = state.copyWith(
      isWhiteScreen: !state.isWhiteScreen,
      isBlackScreen: false,
    );
  }

  void setCustomSlideIndices(List<int>? indices) {
    state = state.copyWith(
      customSlideIndices: indices,
      clearCustomSlideIndices: indices == null,
    );
  }

  void togglePen() {
    state = state.copyWith(
      isPenMode: !state.isPenMode,
      isLaserMode: false,
      isHighlighterMode: false,
    );
  }

  void toggleLaser() {
    state = state.copyWith(
      isLaserMode: !state.isLaserMode,
      isPenMode: false,
      isHighlighterMode: false,
    );
  }

  void toggleHighlighter() {
    state = state.copyWith(
      isHighlighterMode: !state.isHighlighterMode,
      isPenMode: false,
      isLaserMode: false,
    );
  }

  void resetTimer() {
    state = state.copyWith(elapsedSeconds: 0);
  }

  void tickTimer() {
    state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
  }

  /// Records [seconds] for [slideIndex]; grows list as needed.
  void recordSlideTime(int slideIndex, int seconds) {
    final timings = List<int>.from(state.slideTimings);
    while (timings.length <= slideIndex) {
      timings.add(0);
    }
    timings[slideIndex] = seconds;
    state = state.copyWith(slideTimings: timings);
  }

  void resetAll() {
    state = const PresentState();
  }
}

final presentControllerProvider =
    NotifierProvider<PresentController, PresentState>(PresentController.new);
