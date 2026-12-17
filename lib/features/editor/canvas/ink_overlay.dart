import 'package:flutter/material.dart';

import '../../../data/models/ink_stroke.dart';

/// Paints slide annotations in the slide's 800 x 600 coordinate space.
class SlideInkPainter extends CustomPainter {
  final List<InkStroke> strokes;

  const SlideInkPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.length < 2) continue;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(SlideInkPainter oldDelegate) =>
      oldDelegate.strokes != strokes;
}

/// Non-interactive overlay used by read-only slide previews.
class SlideInkOverlay extends StatelessWidget {
  final List<InkStroke> strokes;

  const SlideInkOverlay({super.key, required this.strokes});

  @override
  Widget build(BuildContext context) {
    if (strokes.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(painter: SlideInkPainter(strokes: strokes)),
    );
  }
}
