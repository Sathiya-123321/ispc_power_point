import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../data/models/animation_effect.dart';
import '../../data/models/presentation.dart';
import '../../data/models/slide.dart';
import '../../data/models/slide_element.dart';
import '../editor/canvas/slide_preview.dart';

/// Plays this slide's object animations using the same renderer as the slide
/// preview. The widget is shared by Slide Show and Animations â†’ Preview.
///
/// Click gating is exposed through [AnimatedSlideViewState.advance]: Slide
/// Show calls it before moving to the next slide, so the first clicks play the
/// animation sequence and only the final click advances.
class AnimatedSlideView extends StatefulWidget {
  final Presentation presentation;
  final Slide slide;

  /// Starts any leading With Previous / After Previous group automatically.
  final bool autoStart;

  /// Preview mode: plays every group, one after another, without clicks.
  final bool autoAdvanceGroups;
  final bool showPlaceholders;
  final VoidCallback? onFinished;

  const AnimatedSlideView({
    super.key,
    required this.presentation,
    required this.slide,
    this.autoStart = true,
    this.autoAdvanceGroups = false,
    this.showPlaceholders = false,
    this.onFinished,
  });

  @override
  State<AnimatedSlideView> createState() => AnimatedSlideViewState();
}

class AnimatedSlideViewState extends State<AnimatedSlideView>
    with SingleTickerProviderStateMixin {
  final Stopwatch _clock = Stopwatch();
  final List<_AnimationGroup> _groups = [];
  final Map<String, List<_ScheduledAnimation>> _byElement = {};
  late final Ticker _ticker;

  bool _startedInitial = false;
  bool _finishedNotified = false;
  bool _debugTickLogged = false;
  final Set<String> _debugWrappedElements = {};

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _rebuildSchedule();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startInitialGroups();
    });
  }

  @override
  void didUpdateWidget(covariant AnimatedSlideView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.slide.id != widget.slide.id ||
        oldWidget.slide.animations != widget.slide.animations;
    if (!changed) return;

    _ticker.stop();
    _clock
      ..stop()
      ..reset();
    _rebuildSchedule();
    _startedInitial = false;
    _finishedNotified = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startInitialGroups();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.stop();
    super.dispose();
  }

  bool get hasAnimations => widget.slide.animations.isNotEmpty;

  int get _nowMs => _clock.elapsedMilliseconds;

  void _rebuildSchedule() {
    _groups.clear();
    _byElement.clear();
    _AnimationGroup? current;

    for (final effect in widget.slide.animations) {
      if (effect.isTriggered) {
        final group = _AnimationGroup(
          triggerElementId: effect.triggerElementId,
        );
        group.add(_ScheduledAnimation(effect: effect, startMs: effect.delayMs));
        _groups.add(group);
        current = null;
        continue;
      }

      if (current == null || effect.start == AnimationStart.onClick) {
        current = _AnimationGroup();
        _groups.add(current);
      }

      final int startMs =
          effect.start == AnimationStart.afterPrevious &&
              current.effects.isNotEmpty
          ? current.endMs + effect.delayMs
          : effect.delayMs;
      current.add(_ScheduledAnimation(effect: effect, startMs: startMs));
    }

    for (final group in _groups) {
      for (final scheduled in group.effects) {
        _byElement
            .putIfAbsent(scheduled.effect.elementId, () => [])
            .add(scheduled);
      }
    }
    debugPrint(
      '[ANIM ENGINE] slide=${widget.slide.id} '
      'effects=${widget.slide.animations.length} '
      'elements=${widget.slide.elements.map((e) => e.id).join(",")} '
      'targets=${widget.slide.animations.map((a) => a.elementId).join(",")}',
    );
    _clock.start();
  }

  void _startInitialGroups() {
    if (_startedInitial) return;
    _startedInitial = true;
    if (_groups.isEmpty) {
      _notifyFinished();
      return;
    }
    if (widget.autoAdvanceGroups) {
      _startGroup(_groups.first, _nowMs);
      return;
    }
    if (!widget.autoStart) return;

    final first = _groups.first;
    if (first.isTriggerGroup) return;
    final firstStart = first.effects.isEmpty
        ? AnimationStart.onClick
        : first.effects.first.effect.start;
    if (firstStart != AnimationStart.onClick) {
      _startGroup(first, _nowMs);
    }
  }

  void _startGroup(_AnimationGroup group, int now) {
    if (group.started) return;
    group.started = true;
    group.startedAtMs = now;
    debugPrint(
      '[ANIM ENGINE] GROUP START '
      'effects=${group.effects.length} now=$now '
      'duration=${group.endMs}',
    );
    _finishedNotified = false;
    if (!_ticker.isActive) _ticker.start();
    if (mounted) setState(() {});
  }

  void _onTick(Duration _) {
    if (!mounted) return;
    final now = _nowMs;
    if (!_debugTickLogged) {
      _debugTickLogged = true;
      debugPrint('[ANIM ENGINE] TICKER RUNNING now=$now');
    }

    if (widget.autoAdvanceGroups) {
      final started = _groups.where((group) => group.started).toList();
      if (started.isNotEmpty &&
          started.every((group) => group.isComplete(now))) {
        final next = _groups.indexWhere((group) => !group.started);
        if (next >= 0) {
          _startGroup(_groups[next], now);
        }
      }
    }

    setState(() {});

    if (_allComplete(now)) {
      _ticker.stop();
      _notifyFinished();
    } else if (!_hasRunningWork(now)) {
      // Only unstarted trigger groups remain. Keep the clock running so a
      // later object click can start them without resetting timings.
      _ticker.stop();
    }
  }

  bool _allComplete(int now) {
    return _groups.isNotEmpty &&
        _groups.every((group) => group.started && group.isComplete(now));
  }

  bool _hasRunningWork(int now) {
    for (final group in _groups) {
      if (!group.started) {
        if (widget.autoAdvanceGroups) return true;
        continue;
      }
      if (!group.isComplete(now)) return true;
    }
    return false;
  }

  void _notifyFinished() {
    if (_finishedNotified) return;
    _finishedNotified = true;
    widget.onFinished?.call();
  }

  /// Plays the next click-triggered animation group. Returns true when the
  /// click was consumed by an animation, false when the slideshow should move
  /// to the next slide.
  bool advance() {
    if (_groups.isEmpty || widget.autoAdvanceGroups) return false;
    final next = _groups.indexWhere(
      (group) => !group.started && !group.isTriggerGroup,
    );
    if (next < 0) return false;
    _startGroup(_groups[next], _nowMs);
    return true;
  }

  /// Starts any pending trigger animation attached to the object under
  /// [point] (coordinates are in the slide's 800 Ã— 600 space).
  bool triggerAt(Offset point) {
    SlideElement? hit;
    for (final element in widget.slide.elements.reversed) {
      if (point.dx >= element.x &&
          point.dx <= element.x + element.width &&
          point.dy >= element.y &&
          point.dy <= element.y + element.height) {
        hit = element;
        break;
      }
    }
    if (hit == null) return false;

    final index = _groups.indexWhere(
      (group) =>
          group.isTriggerGroup &&
          !group.started &&
          group.effects.any(
            (scheduled) => scheduled.effect.triggerElementId == hit!.id,
          ),
    );
    if (index < 0) return false;
    _startGroup(_groups[index], _nowMs);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return SlidePreview(
      presentation: widget.presentation,
      slide: widget.slide,
      showPlaceholders: widget.showPlaceholders,
      elementWrapper: _wrapElement,
    );
  }

  Widget _wrapElement(SlideElement element, Widget content) {
    final effects = _byElement[element.id];
    if (_debugWrappedElements.add(element.id)) {
      debugPrint(
        '[ANIM ENGINE] ELEMENT ${element.id} '
        'matchedEffects=${effects?.length ?? 0}',
      );
    }
    if (effects == null || effects.isEmpty) return content;

    // Objects with an entrance animation are hidden until that entrance runs.
    bool visible = !effects.any(
      (scheduled) => scheduled.effect.kind == AnimationKind.entrance,
    );
    bool entranceHasRun = false;

    double opacity = 1.0;
    Offset translation = Offset.zero;
    double scale = 1.0;
    double rotation = 0.0;
    _RevealSpec? reveal;

    for (final scheduled in effects) {
      final effect = scheduled.effect;
      final group = scheduled.group;
      if (group == null) continue;
      if (!group.started) {
        if (effect.kind == AnimationKind.entrance && !entranceHasRun) {
          visible = false;
        }
        continue;
      }

      final localMs = _nowMs - group.startedAtMs - scheduled.startMs;
      final active = localMs < effect.durationMs;
      final t = ((localMs / effect.durationMs).clamp(0.0, 1.0)).toDouble();

      switch (effect.kind) {
        case AnimationKind.entrance:
          entranceHasRun = true;
          visible = true;
          if (!active) break;
          switch (effect.type) {
            case AnimationType.appear:
              break;
            case AnimationType.fade:
              opacity *= t;
            case AnimationType.flyIn:
              final from = _directionOffset(effect.effectiveOption);
              translation += Offset(
                from.dx * (1 - t) * (element.width + 180),
                from.dy * (1 - t) * (element.height + 140),
              );
            case AnimationType.floatIn:
              final from = _directionOffset(effect.effectiveOption);
              translation += Offset(
                from.dx * (1 - t) * 46,
                from.dy * (1 - t) * 46,
              );
              opacity *= t;
            case AnimationType.split:
              reveal = _RevealSpec.split(effect.effectiveOption, t);
            case AnimationType.wipe:
              reveal = _RevealSpec.wipe(effect.effectiveOption, t);
            case AnimationType.shape:
              reveal = _RevealSpec.shape(effect.effectiveOption, t);
            case AnimationType.wheel:
              rotation += (1 - t) * math.pi * 2;
              scale *= 0.25 + 0.75 * t;
              opacity *= t;
            case AnimationType.zoom:
              scale *= 0.3 + 0.7 * t;
              opacity *= t;
            case AnimationType.pulse:
            case AnimationType.teeter:
            case AnimationType.spin:
            case AnimationType.disappear:
            case AnimationType.fadeOut:
            case AnimationType.flyOut:
            case AnimationType.zoomOut:
            case AnimationType.pathRight:
            case AnimationType.pathLeft:
            case AnimationType.pathUp:
            case AnimationType.pathDown:
            case AnimationType.pathArc:
            case AnimationType.pathCircle:
              break;
          }
        case AnimationKind.emphasis:
          if (!visible || !active) break;
          switch (effect.type) {
            case AnimationType.pulse:
              scale *= 1 + 0.12 * math.sin(t * math.pi);
            case AnimationType.teeter:
              rotation += 0.10 * math.sin(t * math.pi * 6) * (1 - t);
            case AnimationType.spin:
              rotation += math.pi * 2 * t;
            case AnimationType.appear:
            case AnimationType.fade:
            case AnimationType.flyIn:
            case AnimationType.floatIn:
            case AnimationType.split:
            case AnimationType.wipe:
            case AnimationType.shape:
            case AnimationType.wheel:
            case AnimationType.zoom:
            case AnimationType.disappear:
            case AnimationType.fadeOut:
            case AnimationType.flyOut:
            case AnimationType.zoomOut:
            case AnimationType.pathRight:
            case AnimationType.pathLeft:
            case AnimationType.pathUp:
            case AnimationType.pathDown:
            case AnimationType.pathArc:
            case AnimationType.pathCircle:
              break;
          }
        case AnimationKind.exit:
          if (!active) {
            if (localMs >= effect.durationMs) visible = false;
            break;
          }
          if (!visible) break;
          switch (effect.type) {
            case AnimationType.disappear:
              opacity = 0;
            case AnimationType.fadeOut:
              opacity *= 1 - t;
            case AnimationType.flyOut:
              final to = _directionOffset(effect.effectiveOption);
              translation += Offset(
                to.dx * t * (element.width + 180),
                to.dy * t * (element.height + 140),
              );
              opacity *= 1 - t;
            case AnimationType.zoomOut:
              scale *= 1 + 0.7 * t;
              opacity *= 1 - t;
            case AnimationType.appear:
            case AnimationType.fade:
            case AnimationType.flyIn:
            case AnimationType.floatIn:
            case AnimationType.split:
            case AnimationType.wipe:
            case AnimationType.shape:
            case AnimationType.wheel:
            case AnimationType.zoom:
            case AnimationType.pulse:
            case AnimationType.teeter:
            case AnimationType.spin:
            case AnimationType.pathRight:
            case AnimationType.pathLeft:
            case AnimationType.pathUp:
            case AnimationType.pathDown:
            case AnimationType.pathArc:
            case AnimationType.pathCircle:
              break;
          }
        case AnimationKind.motionPath:
          if (!visible) break;
          translation += _motionOffset(effect, t);
      }
    }

    if (!visible || opacity <= 0.001) {
      return const SizedBox.shrink();
    }

    Widget result = content;
    if (reveal != null) {
      result = ClipPath(clipper: _RevealClipper(reveal), child: result);
    }
    if (opacity < 0.999) {
      result = Opacity(opacity: opacity.clamp(0.0, 1.0), child: result);
    }
    if (scale != 1.0) {
      result = Transform.scale(scale: scale, child: result);
    }
    if (rotation != 0.0) {
      result = Transform.rotate(angle: rotation, child: result);
    }
    if (translation != Offset.zero) {
      result = Transform.translate(offset: translation, child: result);
    }
    return result;
  }

  Offset _motionOffset(AnimationEffect effect, double t) {
    switch (effect.type) {
      case AnimationType.pathRight:
        return Offset(180 * t, 0);
      case AnimationType.pathLeft:
        return Offset(-180 * t, 0);
      case AnimationType.pathUp:
        return Offset(0, -140 * t);
      case AnimationType.pathDown:
        return Offset(0, 140 * t);
      case AnimationType.pathArc:
        return Offset(180 * t, -90 * math.sin(t * math.pi));
      case AnimationType.pathCircle:
        final angle = t * math.pi * 2;
        return Offset(100 * math.sin(angle), -100 * (1 - math.cos(angle)));
      case AnimationType.appear:
      case AnimationType.fade:
      case AnimationType.flyIn:
      case AnimationType.floatIn:
      case AnimationType.split:
      case AnimationType.wipe:
      case AnimationType.shape:
      case AnimationType.wheel:
      case AnimationType.zoom:
      case AnimationType.pulse:
      case AnimationType.teeter:
      case AnimationType.spin:
      case AnimationType.disappear:
      case AnimationType.fadeOut:
      case AnimationType.flyOut:
      case AnimationType.zoomOut:
        return Offset.zero;
    }
  }

  static Offset _directionOffset(String option) => switch (option) {
    'left' => const Offset(-1, 0),
    'right' => const Offset(1, 0),
    'top' => const Offset(0, -1),
    'bottom' => const Offset(0, 1),
    _ => const Offset(-1, 0),
  };
}

class _AnimationGroup {
  final String triggerElementId;
  final List<_ScheduledAnimation> effects = [];
  bool started = false;
  int startedAtMs = 0;
  int endMs = 0;

  _AnimationGroup({this.triggerElementId = ''});

  bool get isTriggerGroup => triggerElementId.isNotEmpty;

  void add(_ScheduledAnimation animation) {
    animation.group = this;
    effects.add(animation);
    final effectEnd = animation.startMs + animation.effect.durationMs;
    if (effectEnd > endMs) endMs = effectEnd;
  }

  bool isComplete(int now) => now - startedAtMs >= endMs;
}

class _ScheduledAnimation {
  final AnimationEffect effect;
  final int startMs;
  _AnimationGroup? group;

  _ScheduledAnimation({required this.effect, required this.startMs});
}

// â”€â”€ Reveal clippers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

enum _RevealKind { wipe, split, shape }

class _RevealSpec {
  final _RevealKind kind;
  final String option;
  final double progress;

  const _RevealSpec(this.kind, this.option, this.progress);

  factory _RevealSpec.wipe(String option, double progress) =>
      _RevealSpec(_RevealKind.wipe, option, progress);

  factory _RevealSpec.split(String option, double progress) =>
      _RevealSpec(_RevealKind.split, option, progress);

  factory _RevealSpec.shape(String option, double progress) =>
      _RevealSpec(_RevealKind.shape, option, progress);
}

class _RevealClipper extends CustomClipper<Path> {
  final _RevealSpec spec;

  _RevealClipper(this.spec);

  @override
  Path getClip(Size size) {
    final p = spec.progress.clamp(0.0, 1.0);
    final path = Path();
    switch (spec.kind) {
      case _RevealKind.wipe:
        switch (spec.option) {
          case 'right':
            path.addRect(
              Rect.fromLTWH(
                size.width * (1 - p),
                0,
                size.width * p,
                size.height,
              ),
            );
          case 'top':
            path.addRect(Rect.fromLTWH(0, 0, size.width, size.height * p));
          case 'bottom':
            path.addRect(
              Rect.fromLTWH(
                0,
                size.height * (1 - p),
                size.width,
                size.height * p,
              ),
            );
          case 'left':
          default:
            path.addRect(Rect.fromLTWH(0, 0, size.width * p, size.height));
        }
      case _RevealKind.split:
        final horizontal = spec.option.startsWith('horizontal');
        final outward = spec.option.endsWith('Out');
        if (horizontal) {
          final half = size.height / 2;
          final band = half * p;
          if (outward) {
            path.addRect(Rect.fromLTWH(0, half - band, size.width, band));
            path.addRect(Rect.fromLTWH(0, half, size.width, band));
          } else {
            path.addRect(Rect.fromLTWH(0, 0, size.width, band));
            path.addRect(
              Rect.fromLTWH(0, size.height - band, size.width, band),
            );
          }
        } else {
          final half = size.width / 2;
          final band = half * p;
          if (outward) {
            path.addRect(Rect.fromLTWH(half - band, 0, band, size.height));
            path.addRect(Rect.fromLTWH(half, 0, band, size.height));
          } else {
            path.addRect(Rect.fromLTWH(0, 0, band, size.height));
            path.addRect(
              Rect.fromLTWH(size.width - band, 0, band, size.height),
            );
          }
        }
      case _RevealKind.shape:
        final center = size.center(Offset.zero);
        final maxRadius =
            math.sqrt(size.width * size.width + size.height * size.height) / 2;
        switch (spec.option) {
          case 'diamond':
            final r = maxRadius * p;
            path.addPolygon([
              Offset(center.dx, center.dy - r),
              Offset(center.dx + r, center.dy),
              Offset(center.dx, center.dy + r),
              Offset(center.dx - r, center.dy),
            ], true);
          case 'box':
            path.addRect(
              Rect.fromCenter(
                center: center,
                width: size.width * p,
                height: size.height * p,
              ),
            );
          case 'circle':
          default:
            path.addOval(
              Rect.fromCircle(center: center, radius: maxRadius * p),
            );
        }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _RevealClipper oldClipper) =>
      oldClipper.spec.progress != spec.progress ||
      oldClipper.spec.option != spec.option ||
      oldClipper.spec.kind != spec.kind;
}
