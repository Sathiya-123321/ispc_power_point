import 'slide_element.dart';

class ShapeElement extends SlideElement {
  final String shapeType;
  ShapeElement({
    required super.id,
    required super.x,
    required super.y,
    required this.shapeType,
  });
}
