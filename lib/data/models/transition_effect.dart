import 'package:flutter/material.dart';

/// Slide transition types supported by the editor and slide show.
/// The order mirrors the PowerPoint Transitions gallery.
enum SlideTransitionType {
  none,
  morph,
  fade,
  push,
  wipe,
  split,
  reveal,
  randomBars,
  shape,
  uncover,
  cover,
  cut,
  dissolve,
}

extension SlideTransitionTypeX on SlideTransitionType {
  String get label => switch (this) {
    SlideTransitionType.none => 'None',
    SlideTransitionType.morph => 'Morph',
    SlideTransitionType.fade => 'Fade',
    SlideTransitionType.push => 'Push',
    SlideTransitionType.wipe => 'Wipe',
    SlideTransitionType.split => 'Split',
    SlideTransitionType.reveal => 'Reveal',
    SlideTransitionType.randomBars => 'Random Bars',
    SlideTransitionType.shape => 'Shape',
    SlideTransitionType.uncover => 'Uncover',
    SlideTransitionType.cover => 'Cover',
    SlideTransitionType.cut => 'Cut',
    SlideTransitionType.dissolve => 'Dissolve',
  };

  IconData get icon => switch (this) {
    SlideTransitionType.none => Icons.block,
    SlideTransitionType.morph => Icons.auto_awesome,
    SlideTransitionType.fade => Icons.blur_on,
    SlideTransitionType.push => Icons.arrow_upward,
    SlideTransitionType.wipe => Icons.swipe,
    SlideTransitionType.split => Icons.call_split,
    SlideTransitionType.reveal => Icons.visibility,
    SlideTransitionType.randomBars => Icons.reorder,
    SlideTransitionType.shape => Icons.crop_free,
    SlideTransitionType.uncover => Icons.open_in_new,
    SlideTransitionType.cover => Icons.layers,
    SlideTransitionType.cut => Icons.content_cut,
    SlideTransitionType.dissolve => Icons.grain,
  };

  /// Default effect option written to OOXML for this transition.
  String get defaultOption => switch (this) {
    SlideTransitionType.push ||
    SlideTransitionType.wipe ||
    SlideTransitionType.reveal ||
    SlideTransitionType.cover ||
    SlideTransitionType.uncover => 'r',
    SlideTransitionType.split => 'horzOut',
    SlideTransitionType.randomBars => 'horz',
    SlideTransitionType.shape => 'in',
    SlideTransitionType.morph => 'byObject',
    _ => '',
  };
}

/// Per-slide transition and advance settings.
class TransitionEffect {
  final SlideTransitionType type;

  /// Actual transition duration in milliseconds.
  final int durationMs;

  /// Advance to the next slide on a mouse click / tap.
  final bool advanceOnClick;

  /// Automatically advance after [advanceAfterMs].
  final bool advanceAfter;
  final int advanceAfterMs;

  /// Supported sounds: '' / 'Click' / 'Alert'.
  final String sound;

  /// Effect direction / orientation selected from Effect Options.
  final String option;

  const TransitionEffect({
    this.type = SlideTransitionType.none,
    this.durationMs = 700,
    this.advanceOnClick = true,
    this.advanceAfter = false,
    this.advanceAfterMs = 5000,
    this.sound = '',
    this.option = '',
  });

  bool get hasTransition => type != SlideTransitionType.none;

  bool get isDefault =>
      type == SlideTransitionType.none &&
      durationMs == 700 &&
      advanceOnClick &&
      !advanceAfter &&
      advanceAfterMs == 5000 &&
      sound.isEmpty &&
      option.isEmpty;

  TransitionEffect copyWith({
    SlideTransitionType? type,
    int? durationMs,
    bool? advanceOnClick,
    bool? advanceAfter,
    int? advanceAfterMs,
    String? sound,
    String? option,
  }) {
    return TransitionEffect(
      type: type ?? this.type,
      durationMs: durationMs ?? this.durationMs,
      advanceOnClick: advanceOnClick ?? this.advanceOnClick,
      advanceAfter: advanceAfter ?? this.advanceAfter,
      advanceAfterMs: advanceAfterMs ?? this.advanceAfterMs,
      sound: sound ?? this.sound,
      option: option ?? this.option,
    );
  }
}
