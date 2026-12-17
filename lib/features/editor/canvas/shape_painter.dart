import 'package:flutter/material.dart';

class ShapePainterWidget extends StatelessWidget {
  final String shapeType;
  final Color color;
  final Color borderColor;
  final double borderWidth;

  const ShapePainterWidget({
    super.key,
    required this.shapeType,
    this.color = const Color(0xFF4472C4),
    this.borderColor = const Color(0xFF2E5B9A),
    this.borderWidth = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ShapeCustomPainter(
        shapeType: shapeType,
        color: color,
        borderColor: borderColor,
        borderWidth: borderWidth,
      ),
      size: Size.infinite,
    );
  }
}

class _ShapeCustomPainter extends CustomPainter {
  final String shapeType;
  final Color color;
  final Color borderColor;
  final double borderWidth;

  _ShapeCustomPainter({
    required this.shapeType,
    required this.color,
    required this.borderColor,
    required this.borderWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final w = size.width;
    final h = size.height;

    switch (shapeType.toLowerCase()) {
      case 'oval':
      case 'circle':
        final rect = Rect.fromLTWH(
          borderWidth / 2,
          borderWidth / 2,
          w - borderWidth,
          h - borderWidth,
        );
        canvas.drawOval(rect, fillPaint);
        canvas.drawOval(rect, strokePaint);
        break;

      case 'rounded rectangle':
        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            borderWidth / 2,
            borderWidth / 2,
            w - borderWidth,
            h - borderWidth,
          ),
          const Radius.circular(8.0),
        );
        canvas.drawRRect(rrect, fillPaint);
        canvas.drawRRect(rrect, strokePaint);
        break;

      case 'triangle':
        final path = Path()
          ..moveTo(w / 2, borderWidth)
          ..lineTo(w - borderWidth, h - borderWidth)
          ..lineTo(borderWidth, h - borderWidth)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;

      case 'diamond':
        final path = Path()
          ..moveTo(w / 2, borderWidth)
          ..lineTo(w - borderWidth, h / 2)
          ..lineTo(w / 2, h - borderWidth)
          ..lineTo(borderWidth, h / 2)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;

      case 'line':
        canvas.drawLine(
          Offset(borderWidth, h / 2),
          Offset(w - borderWidth, h / 2),
          strokePaint..strokeWidth = 2.0,
        );
        break;

      case 'arrow line':
      case 'right arrow':
        final path = Path()
          ..moveTo(borderWidth, h * 0.35)
          ..lineTo(w * 0.65, h * 0.35)
          ..lineTo(w * 0.65, borderWidth)
          ..lineTo(w - borderWidth, h / 2)
          ..lineTo(w * 0.65, h - borderWidth)
          ..lineTo(w * 0.65, h * 0.65)
          ..lineTo(borderWidth, h * 0.65)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;

      case 'left arrow':
        final path = Path()
          ..moveTo(w - borderWidth, h * 0.35)
          ..lineTo(w * 0.35, h * 0.35)
          ..lineTo(w * 0.35, borderWidth)
          ..lineTo(borderWidth, h / 2)
          ..lineTo(w * 0.35, h - borderWidth)
          ..lineTo(w * 0.35, h * 0.65)
          ..lineTo(w - borderWidth, h * 0.65)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;

      case 'star 5-point':
      case 'star':
        final path = Path();
        final double outerRadius = w / 2 - borderWidth;
        final double innerRadius = outerRadius * 0.45;
        final double cx = w / 2;
        final double cy = h / 2;
        for (int i = 0; i < 10; i++) {
          final r = i.isEven ? outerRadius : innerRadius;
          final angle = (i * 36 - 90) * 3.1415926535 / 180;
          final x = cx + r * mathCos(angle);
          final y = cy + r * mathSin(angle);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;

      case 'speech bubble':
      case 'callout':
        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            borderWidth,
            borderWidth,
            w - borderWidth * 2,
            h * 0.75,
          ),
          const Radius.circular(6.0),
        );
        final path = Path()
          ..addRRect(rrect)
          ..moveTo(w * 0.25, h * 0.75)
          ..lineTo(w * 0.15, h - borderWidth)
          ..lineTo(w * 0.4, h * 0.75);
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;

      case 'rectangle':
      default:
        final rect = Rect.fromLTWH(
          borderWidth / 2,
          borderWidth / 2,
          w - borderWidth,
          h - borderWidth,
        );
        canvas.drawRect(rect, fillPaint);
        canvas.drawRect(rect, strokePaint);
        break;
    }
  }

  double mathCos(double radians) {
    return _fastCos(radians);
  }

  double mathSin(double radians) {
    return _fastSin(radians);
  }

  double _fastCos(double r) {
    // Basic Taylor or Dart math approximation
    return _cos(r);
  }

  double _fastSin(double r) {
    return _sin(r);
  }

  double _sin(double r) {
    // Normalization to -pi .. pi
    while (r < -3.14159265) {
      r += 6.2831853;
    }
    while (r > 3.14159265) {
      r -= 6.2831853;
    }
    return r - (r * r * r) / 6.0 + (r * r * r * r * r) / 120.0;
  }

  double _cos(double r) {
    return _sin(r + 1.57079632679);
  }

  @override
  bool shouldRepaint(covariant _ShapeCustomPainter oldDelegate) {
    return oldDelegate.shapeType != shapeType ||
        oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor;
  }
}
