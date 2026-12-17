import 'slide_element.dart';

class ChartElement extends SlideElement {
  final String chartType;
  ChartElement({
    required super.id,
    required super.x,
    required super.y,
    required this.chartType,
  });
}
