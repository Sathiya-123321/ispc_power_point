import 'slide_element.dart';

class ImageElement extends SlideElement {
  ImageElement({
    required super.id,
    required super.x,
    required super.y,
    required super.imagePath,
  }) : super(type: SlideElementType.image);
}
