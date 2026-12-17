import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SlideShowType { presentedBySpeaker, browsedByIndividual, browsedAtKiosk }

class SettingsState {
  final bool showGrid;
  final bool hasSelectedGridlines;
  final bool snapToGrid;
  final bool autosaveEnabled;
  final int autosaveSeconds;

  // Slide Show
  final SlideShowType slideShowType;
  final bool slideShowLoop;
  final bool slideShowNarration;
  final bool slideShowAnimation;
  final bool slideShowMediaControls;
  final bool slideShowUseTimings;
  final bool slideShowPresenterView;
  final String slideShowMonitor;
  final String slideShowResolution;
  final bool slideShowSubtitles;
  final String slideShowSubtitleStyle;

  const SettingsState({
    this.showGrid = false,
    this.hasSelectedGridlines = false,
    this.snapToGrid = false,
    this.autosaveEnabled = true,
    this.autosaveSeconds = 60,
    this.slideShowType = SlideShowType.presentedBySpeaker,
    this.slideShowLoop = false,
    this.slideShowNarration = true,
    this.slideShowAnimation = true,
    this.slideShowMediaControls = true,
    this.slideShowUseTimings = false,
    this.slideShowPresenterView = true,
    this.slideShowMonitor = 'Automatic',
    this.slideShowResolution = 'Use Current Resolution',
    this.slideShowSubtitles = false,
    this.slideShowSubtitleStyle = 'Below Slide',
  });

  SettingsState copyWith({
    bool? showGrid,
    bool? hasSelectedGridlines,
    bool? snapToGrid,
    bool? autosaveEnabled,
    int? autosaveSeconds,
    SlideShowType? slideShowType,
    bool? slideShowLoop,
    bool? slideShowNarration,
    bool? slideShowAnimation,
    bool? slideShowMediaControls,
    bool? slideShowUseTimings,
    bool? slideShowPresenterView,
    String? slideShowMonitor,
    String? slideShowResolution,
    bool? slideShowSubtitles,
    String? slideShowSubtitleStyle,
  }) {
    return SettingsState(
      showGrid: showGrid ?? this.showGrid,
      hasSelectedGridlines: hasSelectedGridlines ?? this.hasSelectedGridlines,
      snapToGrid: snapToGrid ?? this.snapToGrid,
      autosaveEnabled: autosaveEnabled ?? this.autosaveEnabled,
      autosaveSeconds: autosaveSeconds ?? this.autosaveSeconds,
      slideShowType: slideShowType ?? this.slideShowType,
      slideShowLoop: slideShowLoop ?? this.slideShowLoop,
      slideShowNarration: slideShowNarration ?? this.slideShowNarration,
      slideShowAnimation: slideShowAnimation ?? this.slideShowAnimation,
      slideShowMediaControls:
          slideShowMediaControls ?? this.slideShowMediaControls,
      slideShowUseTimings: slideShowUseTimings ?? this.slideShowUseTimings,
      slideShowPresenterView:
          slideShowPresenterView ?? this.slideShowPresenterView,
      slideShowMonitor: slideShowMonitor ?? this.slideShowMonitor,
      slideShowResolution: slideShowResolution ?? this.slideShowResolution,
      slideShowSubtitles: slideShowSubtitles ?? this.slideShowSubtitles,
      slideShowSubtitleStyle:
          slideShowSubtitleStyle ?? this.slideShowSubtitleStyle,
    );
  }
}

/// Persisted editor settings. Initialised once from [initialize] in main().
class SettingsController extends Notifier<SettingsState> {
  static SharedPreferences? _prefs;

  static Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static const _kShowGrid = 'options.showGrid';
  static const _kSnapToGrid = 'options.snapToGrid';
  static const _kAutosave = 'options.autosaveEnabled';
  static const _kAutosaveSeconds = 'options.autosaveSeconds';
  static const _kShowType = 'slideshow.type';
  static const _kShowLoop = 'slideshow.loop';
  static const _kShowNarration = 'slideshow.narration';
  static const _kShowAnimation = 'slideshow.animation';
  static const _kShowMediaControls = 'slideshow.mediaControls';
  static const _kShowUseTimings = 'slideshow.useTimings';
  static const _kShowPresenterView = 'slideshow.presenterView';
  static const _kShowMonitor = 'slideshow.monitor';
  static const _kShowResolution = 'slideshow.resolution';
  static const _kShowSubtitles = 'slideshow.subtitles';
  static const _kShowSubtitleStyle = 'slideshow.subtitleStyle';

  @override
  SettingsState build() {
    final p = _prefs;
    final typeName = p?.getString(_kShowType);
    final type = SlideShowType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => SlideShowType.presentedBySpeaker,
    );
    return SettingsState(
      showGrid: p?.getBool(_kShowGrid) ?? false,
      snapToGrid: p?.getBool(_kSnapToGrid) ?? false,
      autosaveEnabled: p?.getBool(_kAutosave) ?? true,
      autosaveSeconds: p?.getInt(_kAutosaveSeconds) ?? 60,
      slideShowType: type,
      slideShowLoop: p?.getBool(_kShowLoop) ?? false,
      slideShowNarration: p?.getBool(_kShowNarration) ?? true,
      slideShowAnimation: p?.getBool(_kShowAnimation) ?? true,
      slideShowMediaControls: p?.getBool(_kShowMediaControls) ?? true,
      slideShowUseTimings: p?.getBool(_kShowUseTimings) ?? false,
      slideShowPresenterView: p?.getBool(_kShowPresenterView) ?? true,
      slideShowMonitor: p?.getString(_kShowMonitor) ?? 'Automatic',
      slideShowResolution:
          p?.getString(_kShowResolution) ?? 'Use Current Resolution',
      slideShowSubtitles: p?.getBool(_kShowSubtitles) ?? false,
      slideShowSubtitleStyle:
          p?.getString(_kShowSubtitleStyle) ?? 'Below Slide',
    );
  }

  Future<void> setShowGrid(bool value) async {
    state = state.copyWith(showGrid: value, hasSelectedGridlines: true);
    await _prefs?.setBool(_kShowGrid, value);
  }

  Future<void> setSnapToGrid(bool value) async {
    state = state.copyWith(snapToGrid: value);
    await _prefs?.setBool(_kSnapToGrid, value);
  }

  Future<void> setAutosaveEnabled(bool value) async {
    state = state.copyWith(autosaveEnabled: value);
    await _prefs?.setBool(_kAutosave, value);
  }

  Future<void> setAutosaveSeconds(int value) async {
    final seconds = value.clamp(15, 600);
    state = state.copyWith(autosaveSeconds: seconds);
    await _prefs?.setInt(_kAutosaveSeconds, seconds);
  }

  Future<void> setSlideShowType(SlideShowType value) async {
    state = state.copyWith(slideShowType: value);
    await _prefs?.setString(_kShowType, value.name);
  }

  Future<void> setSlideShowLoop(bool value) async {
    state = state.copyWith(slideShowLoop: value);
    await _prefs?.setBool(_kShowLoop, value);
  }

  Future<void> setSlideShowNarration(bool value) async {
    state = state.copyWith(slideShowNarration: value);
    await _prefs?.setBool(_kShowNarration, value);
  }

  Future<void> setSlideShowAnimation(bool value) async {
    state = state.copyWith(slideShowAnimation: value);
    await _prefs?.setBool(_kShowAnimation, value);
  }

  Future<void> setSlideShowMediaControls(bool value) async {
    state = state.copyWith(slideShowMediaControls: value);
    await _prefs?.setBool(_kShowMediaControls, value);
  }

  Future<void> setSlideShowUseTimings(bool value) async {
    state = state.copyWith(slideShowUseTimings: value);
    await _prefs?.setBool(_kShowUseTimings, value);
  }

  Future<void> setSlideShowPresenterView(bool value) async {
    state = state.copyWith(slideShowPresenterView: value);
    await _prefs?.setBool(_kShowPresenterView, value);
  }

  Future<void> setSlideShowMonitor(String value) async {
    state = state.copyWith(slideShowMonitor: value);
    await _prefs?.setString(_kShowMonitor, value);
  }

  Future<void> setSlideShowResolution(String value) async {
    state = state.copyWith(slideShowResolution: value);
    await _prefs?.setString(_kShowResolution, value);
  }

  Future<void> setSlideShowSubtitles(bool value) async {
    state = state.copyWith(slideShowSubtitles: value);
    await _prefs?.setBool(_kShowSubtitles, value);
  }

  Future<void> setSlideShowSubtitleStyle(String value) async {
    state = state.copyWith(slideShowSubtitleStyle: value);
    await _prefs?.setString(_kShowSubtitleStyle, value);
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, SettingsState>(SettingsController.new);
