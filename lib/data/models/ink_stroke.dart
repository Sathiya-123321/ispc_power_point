import 'dart:ui';

/// A freehand annotation stroke stored in slide coordinates (800 x 600), so
/// it scales with the slide and survives save/reopen round-trips.
class InkStroke {
  final List<Offset> points;
  final int color;
  final double width;
  final bool isHighlighter;

  const InkStroke({
    required this.points,
    this.color = 0xFFE53935,
    this.width = 2.5,
    this.isHighlighter = false,
  });

  Map<String, Object?> toJson() {
    return {
      'points': [
        for (final point in points) [point.dx, point.dy],
      ],
      'color': color,
      'width': width,
      'isHighlighter': isHighlighter,
    };
  }

  factory InkStroke.fromJson(Map<String, Object?> json) {
    final rawPoints = json['points'];
    final points = <Offset>[];
    if (rawPoints is List) {
      for (final raw in rawPoints) {
        if (raw is List && raw.length >= 2) {
          final x = raw[0];
          final y = raw[1];
          if (x is num && y is num) {
            points.add(Offset(x.toDouble(), y.toDouble()));
          }
        }
      }
    }
    return InkStroke(
      points: points,
      color: json['color'] is int ? json['color']! as int : 0xFFE53935,
      width: json['width'] is num
          ? (json['width']! as num).toDouble().clamp(1.0, 40.0)
          : 2.5,
      isHighlighter: json['isHighlighter'] == true,
    );
  }
}
