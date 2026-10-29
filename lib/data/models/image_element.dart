import 'slide_element.dart';
class ImageElement extends SlideElement {
  final String imagePath;
  ImageElement({required super.id, required super.x, required super.y, required this.imagePath});
}
