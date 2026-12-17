import 'package:flutter/material.dart';

/// The four PowerPoint animation categories.
enum AnimationKind {
  entrance('Entrance'),
  emphasis('Emphasis'),
  exit('Exit'),
  motionPath('Motion Paths');

  const AnimationKind(this.label);

  final String label;
}

/// When an animation starts relative to the rest of the slide sequence.
enum AnimationStart {
  onClick('On Click'),
  withPrevious('With Previous'),
  afterPrevious('After Previous');

  const AnimationStart(this.label);

  final String label;
}

/// One concrete option shown by Animations → Effect Options.
class AnimationOption {
  final String value;
  final String label;

  const AnimationOption(this.value, this.label);
}

/// Every animation this build implements. Only effects listed here are exposed
/// in the ribbon, so the UI never claims support for something the playback
/// engine cannot render.
enum AnimationType {
  // ── Entrance ──────────────────────────────────────────────────────────────
  appear(
    'Appear',
    AnimationKind.entrance,
    Icons.visibility_outlined,
    defaultDurationMs: 10,
  ),
  fade('Fade', AnimationKind.entrance, Icons.blur_on_outlined),
  flyIn(
    'Fly In',
    AnimationKind.entrance,
    Icons.flight_land_outlined,
    defaultDurationMs: 600,
  ),
  floatIn(
    'Float In',
    AnimationKind.entrance,
    Icons.vertical_align_bottom,
    defaultDurationMs: 600,
  ),
  split(
    'Split',
    AnimationKind.entrance,
    Icons.vertical_split_outlined,
    defaultOption: 'horizontalOut',
  ),
  wipe(
    'Wipe',
    AnimationKind.entrance,
    Icons.swipe_right_alt_outlined,
    defaultOption: 'left',
  ),
  shape(
    'Shape',
    AnimationKind.entrance,
    Icons.circle_outlined,
    defaultOption: 'circle',
  ),
  wheel(
    'Wheel',
    AnimationKind.entrance,
    Icons.rotate_right,
    defaultDurationMs: 800,
  ),
  zoom('Zoom', AnimationKind.entrance, Icons.zoom_in, defaultDurationMs: 550),

  // ── Emphasis ──────────────────────────────────────────────────────────────
  pulse('Pulse', AnimationKind.emphasis, Icons.monitor_heart_outlined),
  teeter('Teeter', AnimationKind.emphasis, Icons.swap_horiz),
  spin(
    'Spin',
    AnimationKind.emphasis,
    Icons.rotate_90_degrees_ccw_outlined,
    defaultDurationMs: 1000,
  ),

  // ── Exit ──────────────────────────────────────────────────────────────────
  disappear(
    'Disappear',
    AnimationKind.exit,
    Icons.visibility_off_outlined,
    defaultDurationMs: 10,
  ),
  fadeOut('Fade', AnimationKind.exit, Icons.blur_off_outlined),
  flyOut(
    'Fly Out',
    AnimationKind.exit,
    Icons.flight_takeoff_outlined,
    defaultDurationMs: 600,
  ),
  zoomOut(
    'Zoom Out',
    AnimationKind.exit,
    Icons.zoom_out,
    defaultDurationMs: 550,
  ),

  // ── Motion paths ──────────────────────────────────────────────────────────
  pathRight(
    'Path: Right',
    AnimationKind.motionPath,
    Icons.arrow_forward,
    defaultDurationMs: 800,
  ),
  pathLeft(
    'Path: Left',
    AnimationKind.motionPath,
    Icons.arrow_back,
    defaultDurationMs: 800,
  ),
  pathUp(
    'Path: Up',
    AnimationKind.motionPath,
    Icons.arrow_upward,
    defaultDurationMs: 800,
  ),
  pathDown(
    'Path: Down',
    AnimationKind.motionPath,
    Icons.arrow_downward,
    defaultDurationMs: 800,
  ),
  pathArc(
    'Path: Arc',
    AnimationKind.motionPath,
    Icons.trending_up,
    defaultDurationMs: 1000,
  ),
  pathCircle(
    'Path: Circle',
    AnimationKind.motionPath,
    Icons.loop_outlined,
    defaultDurationMs: 1200,
  );

  const AnimationType(
    this.label,
    this.kind,
    this.icon, {
    this.defaultDurationMs = 500,
    this.defaultOption = '',
  });

  final String label;
  final AnimationKind kind;
  final IconData icon;
  final int defaultDurationMs;
  final String defaultOption;

  static List<AnimationType> byKind(AnimationKind kind) =>
      values.where((type) => type.kind == kind).toList();

  static List<AnimationType> get galleryTypes => const [
    appear,
    fade,
    flyIn,
    floatIn,
    split,
    wipe,
    shape,
    wheel,
    zoom,
  ];

  /// Effect Options are only offered where the playback renderer actually
  /// understands the variation.
  List<AnimationOption> get options {
    switch (this) {
      case flyIn:
      case floatIn:
        return const [
          AnimationOption('left', 'From Left'),
          AnimationOption('right', 'From Right'),
          AnimationOption('top', 'From Top'),
          AnimationOption('bottom', 'From Bottom'),
        ];
      case flyOut:
        return const [
          AnimationOption('left', 'To Left'),
          AnimationOption('right', 'To Right'),
          AnimationOption('top', 'To Top'),
          AnimationOption('bottom', 'To Bottom'),
        ];
      case wipe:
        return const [
          AnimationOption('left', 'From Left'),
          AnimationOption('right', 'From Right'),
          AnimationOption('top', 'From Top'),
          AnimationOption('bottom', 'From Bottom'),
        ];
      case split:
        return const [
          AnimationOption('horizontalOut', 'Horizontal Out'),
          AnimationOption('horizontalIn', 'Horizontal In'),
          AnimationOption('verticalOut', 'Vertical Out'),
          AnimationOption('verticalIn', 'Vertical In'),
        ];
      case shape:
        return const [
          AnimationOption('circle', 'Circle'),
          AnimationOption('diamond', 'Diamond'),
          AnimationOption('box', 'Box'),
        ];
      case appear:
      case fade:
      case wheel:
      case zoom:
      case pulse:
      case teeter:
      case spin:
      case disappear:
      case fadeOut:
      case zoomOut:
      case pathRight:
      case pathLeft:
      case pathUp:
      case pathDown:
      case pathArc:
      case pathCircle:
        return const [];
    }
  }

  bool get hasOptions => options.isNotEmpty;
}

/// A single object animation stored on a slide. The list order on [Slide] is
/// the playback order used by the Animation Pane and Slide Show.
class AnimationEffect {
  final String id;

  /// [SlideElement.id] the animation applies to.
  final String elementId;
  final AnimationType type;
  final String option;
  final AnimationStart start;
  final int durationMs;
  final int delayMs;

  /// When set, this animation is started by clicking this element during the
  /// slideshow instead of by a normal advance click.
  final String triggerElementId;

  const AnimationEffect({
    required this.id,
    required this.elementId,
    required this.type,
    this.option = '',
    this.start = AnimationStart.onClick,
    this.durationMs = 500,
    this.delayMs = 0,
    this.triggerElementId = '',
  });

  AnimationKind get kind => type.kind;

  String get effectiveOption => option.isNotEmpty ? option : type.defaultOption;

  bool get isTriggered => triggerElementId.isNotEmpty;

  AnimationEffect copyWith({
    String? id,
    String? elementId,
    AnimationType? type,
    String? option,
    AnimationStart? start,
    int? durationMs,
    int? delayMs,
    String? triggerElementId,
  }) {
    return AnimationEffect(
      id: id ?? this.id,
      elementId: elementId ?? this.elementId,
      type: type ?? this.type,
      option: option ?? this.option,
      start: start ?? this.start,
      durationMs: durationMs ?? this.durationMs,
      delayMs: delayMs ?? this.delayMs,
      triggerElementId: triggerElementId ?? this.triggerElementId,
    );
  }
}
