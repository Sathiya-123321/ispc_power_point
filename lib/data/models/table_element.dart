import 'slide_element.dart';

class TableElement extends SlideElement {
  TableElement({
    required super.id,
    required super.x,
    required super.y,
    required super.rows,
    required super.columns,
  }) : super(type: SlideElementType.table);
}
