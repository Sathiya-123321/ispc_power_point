import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/transition_effect.dart';

/// Plays a PowerPoint-style transition whenever [slideKey] changes.
///
/// The previous slide is kept alive for the duration of the animation and is
/// composited with the incoming slide. This is shared by Slide Show and the
/// Transition ribbon preview so both behave identically.
class SlideTransitionView extends StatefulWidget {
  final Widget child;
  final Object slideKey;
  final TransitionEffect transition;

  /// Optional outgoing frame used when the view first mounts (preview).
  final Widget? initialPrevious;

  const SlideTransitionView({
    super.key,
    required this.child,
    required this.slideKey,
    required this.transition,
    this.initialPrevious,
  });

  @override
  State<SlideTransitionView> createState() => _SlideTransitionViewState();
}

class _SlideTransitionViewState extends State<SlideTransitionView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Widget? _previous;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _previous = null);
        }
      });

    if (widget.initialPrevious != null && _animates) {
      _previous = widget.initialPrevious;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward(from: 0);
      });
    }
  }

  @override
  void didUpdateWidget(covariant SlideTransitionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = _duration;
    if (oldWidget.slideKey != widget.slideKey) {
      if (_animates) {
        _previous = oldWidget.child;
        _controller.forward(from: 0);
      } else {
        _previous = null;
        _controller.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Duration get _duration =>
      Duration(milliseconds: widget.transition.durationMs.clamp(50, 60000));

  bool get _animates =>
      widget.transition.type != SlideTransitionType.none &&
      widget.transition.type != SlideTransitionType.cut;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final previous = _previous;
          if (previous == null || _controller.isDismissed) {
            return widget.child;
          }

          final raw = _controller.value.clamp(0.0, 1.0);
          final t = _useEasedCurve ? Curves.easeInOutCubic.transform(raw) : raw;

          if (widget.transition.type == SlideTransitionType.uncover) {
            return Stack(
              fit: StackFit.expand,
              children: [widget.child, _buildOutgoing(previous, t)],
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              _buildOutgoing(previous, t),
              _buildIncoming(widget.child, t),
            ],
          );
        },
      ),
    );
  }

  bool get _useEasedCurve => switch (widget.transition.type) {
    SlideTransitionType.fade ||
    SlideTransitionType.morph ||
    SlideTransitionType.dissolve => true,
    _ => false,
  };

  String get _option {
    final option = widget.transition.option;
    return option.isNotEmpty ? option : widget.transition.type.defaultOption;
  }

  Widget _buildIncoming(Widget child, double t) {
    switch (widget.transition.type) {
      case SlideTransitionType.none:
      case SlideTransitionType.cut:
        return child;
      case SlideTransitionType.fade:
        return Opacity(opacity: t, child: child);
      case SlideTransitionType.dissolve:
        return Opacity(opacity: t * t * (3 - 2 * t), child: child);
      case SlideTransitionType.morph:
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.965 + 0.035 * t, child: child),
        );
      case SlideTransitionType.push:
        return FractionalTranslation(
          translation: _directionOffset(_option) * (1 - t),
          child: child,
        );
      case SlideTransitionType.cover:
        return FractionalTranslation(
          translation: _directionOffset(_option) * (1 - t),
          child: child,
        );
      case SlideTransitionType.uncover:
        return child;
      case SlideTransitionType.wipe:
        return ClipRect(
          clipper: _DirectionRevealClipper(progress: t, direction: _option),
          child: child,
        );
      case SlideTransitionType.reveal:
        final direction = _option.startsWith('l') ? 'l' : 'r';
        final revealed = ClipRect(
          clipper: _DirectionRevealClipper(progress: t, direction: direction),
          child: child,
        );
        if (!_option.endsWith('Black')) return revealed;
        return Stack(
          fit: StackFit.expand,
          children: [
            revealed,
            IgnorePointer(
              child: Opacity(
                opacity: (1 - (2 * t - 1).abs()).clamp(0.0, 1.0) * 0.9,
                child: const ColoredBox(color: Colors.black),
              ),
            ),
          ],
        );
      case SlideTransitionType.split:
        return ClipPath(
          clipper: _SplitClipper(progress: t, option: _option),
          child: child,
        );
      case SlideTransitionType.randomBars:
        return ClipPath(
          clipper: _RandomBarsClipper(
            progress: t,
            horizontal: _option != 'vert',
          ),
          child: child,
        );
      case SlideTransitionType.shape:
        return ClipPath(
          clipper: _ShapeClipper(progress: t, growing: _option != 'out'),
          child: child,
        );
    }
  }

  Widget _buildOutgoing(Widget child, double t) {
    switch (widget.transition.type) {
      case SlideTransitionType.none:
      case SlideTransitionType.cut:
        return const SizedBox.shrink();
      case SlideTransitionType.fade:
        return Opacity(opacity: 1 - t, child: child);
      case SlideTransitionType.dissolve:
        return Opacity(opacity: 1 - t, child: child);
      case SlideTransitionType.morph:
        return Opacity(
          opacity: 1 - t,
          child: Transform.scale(scale: 1.0 + 0.035 * t, child: child),
        );
      case SlideTransitionType.push:
        return FractionalTranslation(
          translation: -_directionOffset(_option) * t,
          child: child,
        );
      case SlideTransitionType.cover:
        return child;
      case SlideTransitionType.uncover:
        return ClipRect(
          clipper: _DirectionRevealClipper(progress: 1 - t, direction: _option),
          child: child,
        );
      case SlideTransitionType.wipe:
      case SlideTransitionType.reveal:
      case SlideTransitionType.split:
      case SlideTransitionType.randomBars:
      case SlideTransitionType.shape:
        return child;
    }
  }

  static Offset _directionOffset(String option) => switch (option) {
    'l' => const Offset(-1, 0),
    'r' => const Offset(1, 0),
    't' => const Offset(0, -1),
    'b' => const Offset(0, 1),
    _ => const Offset(1, 0),
  };
}

class _DirectionRevealClipper extends CustomClipper<Rect> {
  final double progress;
  final String direction;

  _DirectionRevealClipper({required this.progress, required this.direction});

  @override
  Rect getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    switch (direction) {
      case 'l':
        return Rect.fromLTWH(0, 0, size.width * p, size.height);
      case 't':
        return Rect.fromLTWH(0, 0, size.width, size.height * p);
      case 'b':
        return Rect.fromLTWH(
          0,
          size.height * (1 - p),
          size.width,
          size.height * p,
        );
      case 'r':
      default:
        return Rect.fromLTWH(
          size.width * (1 - p),
          0,
          size.width * p,
          size.height,
        );
    }
  }

  @override
  bool shouldReclip(covariant _DirectionRevealClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.direction != direction;
}

class _SplitClipper extends CustomClipper<Path> {
  final double progress;
  final String option;

  _SplitClipper({required this.progress, required this.option});

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    final path = Path();
    final horizontal = option.startsWith('horz');
    final outward = option.endsWith('Out');

    if (horizontal) {
      final half = size.height / 2;
      final band = half * p;
      if (outward) {
        path.addRect(Rect.fromLTWH(0, half - band, size.width, band));
        path.addRect(Rect.fromLTWH(0, half, size.width, band));
      } else {
        path.addRect(Rect.fromLTWH(0, 0, size.width, band));
        path.addRect(Rect.fromLTWH(0, size.height - band, size.width, band));
      }
    } else {
      final half = size.width / 2;
      final band = half * p;
      if (outward) {
        path.addRect(Rect.fromLTWH(half - band, 0, band, size.height));
        path.addRect(Rect.fromLTWH(half, 0, band, size.height));
      } else {
        path.addRect(Rect.fromLTWH(0, 0, band, size.height));
        path.addRect(Rect.fromLTWH(size.width - band, 0, band, size.height));
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _SplitClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.option != option;
}

class _RandomBarsClipper extends CustomClipper<Path> {
  final double progress;
  final bool horizontal;

  _RandomBarsClipper({required this.progress, required this.horizontal});

  static const int _barCount = 18;
  static final List<double> _thresholds = List<double>.generate(_barCount, (i) {
    return ((i * 37 + 11) % 97) / 97.0;
  });

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    final path = Path();
    for (int i = 0; i < _barCount; i++) {
      if (_thresholds[i] > p) continue;
      if (horizontal) {
        final h = size.height / _barCount;
        path.addRect(Rect.fromLTWH(0, i * h, size.width, h + 0.5));
      } else {
        final w = size.width / _barCount;
        path.addRect(Rect.fromLTWH(i * w, 0, w + 0.5, size.height));
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _RandomBarsClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.horizontal != horizontal;
}

class _ShapeClipper extends CustomClipper<Path> {
  final double progress;
  final bool growing;

  _ShapeClipper({required this.progress, required this.growing});

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    final maxRadius =
        math.sqrt(size.width * size.width + size.height * size.height) / 2;
    final radius = growing ? maxRadius * p : maxRadius * (1 - p);
    final circle = Path()
      ..addOval(
        Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
      );

    if (growing) return circle;

    return Path.combine(
      PathOperation.difference,
      Path()..addRect(rect),
      circle,
    );
  }

  @override
  bool shouldReclip(covariant _ShapeClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.growing != growing;
}
