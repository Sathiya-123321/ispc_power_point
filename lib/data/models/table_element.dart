import 'slide_element.dart';
class TableElement extends SlideElement {
  final int rows;
  final int columns;
  TableElement({required super.id, required super.x, required super.y, required this.rows, required this.columns});
}
