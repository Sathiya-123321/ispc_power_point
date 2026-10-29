import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State for the presentation / rehearse playback controller.
class PresentState {
  final int currentSlideIndex;
  final bool isBlackScreen;
  final bool isPenMode;
  final bool isLaserMode;
  final bool isHighlighterMode;
  final int elapsedSeconds;
  final List<int> slideTimings;

  const PresentState({
    this.currentSlideIndex = 0,
    this.isBlackScreen = false,
    this.isPenMode = false,
    this.isLaserMode = false,
    this.isHighlighterMode = false,
    this.elapsedSeconds = 0,
    this.slideTimings = const [],
  });

  PresentState copyWith({
    int? currentSlideIndex,
    bool? isBlackScreen,
    bool? isPenMode,
    bool? isLaserMode,
    bool? isHighlighterMode,
    int? elapsedSeconds,
    List<int>? slideTimings,
  }) {
    return PresentState(
      currentSlideIndex: currentSlideIndex ?? this.currentSlideIndex,
      isBlackScreen: isBlackScreen ?? this.isBlackScreen,
      isPenMode: isPenMode ?? this.isPenMode,
      isLaserMode: isLaserMode ?? this.isLaserMode,
      isHighlighterMode: isHighlighterMode ?? this.isHighlighterMode,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      slideTimings: slideTimings ?? this.slideTimings,
    );
  }
}

class PresentController extends Notifier<PresentState> {
  @override
  PresentState build() => const PresentState();

  void nextSlide(int totalSlides) {
    if (state.currentSlideIndex < totalSlides - 1) {
      state = state.copyWith(
        currentSlideIndex: state.currentSlideIndex + 1,
        isBlackScreen: false,
      );
    }
  }

  void previousSlide(int totalSlides) {
    if (state.currentSlideIndex > 0) {
      state = state.copyWith(
        currentSlideIndex: state.currentSlideIndex - 1,
        isBlackScreen: false,
      );
    }
  }

  void goToSlide(int index) {
    state = state.copyWith(currentSlideIndex: index, isBlackScreen: false);
  }

  void toggleBlack() {
    state = state.copyWith(isBlackScreen: !state.isBlackScreen);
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
