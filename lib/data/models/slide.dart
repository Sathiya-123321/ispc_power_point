import 'package:uuid/uuid.dart';
import 'slide_element.dart';

enum SlideLayoutType { titleSlide, titleAndContent, blank }

class Slide {
  final String id;
  final int index;
  final SlideLayoutType layout;
  final List<SlideElement> elements;
  final String notes;

  const Slide({
    required this.id,
    required this.index,
    this.layout = SlideLayoutType.titleSlide,
    this.elements = const [],
    this.notes = '',
  });

  Slide copyWith({
    String? id,
    int? index,
    SlideLayoutType? layout,
    List<SlideElement>? elements,
    String? notes,
  }) {
    return Slide(
      id: id ?? this.id,
      index: index ?? this.index,
      layout: layout ?? this.layout,
      elements: elements ?? this.elements,
      notes: notes ?? this.notes,
    );
  }

  static Slide createDefault({required int index, SlideLayoutType layout = SlideLayoutType.titleSlide}) {
    const uuid = Uuid();
    final List<SlideElement> defaultElements = [];

    if (layout == SlideLayoutType.titleSlide) {
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 60,
          y: 130,
          width: 680,
          height: 100,
          text: '',
          fontSize: 44,
          isBold: true,
          isPlaceholder: true,
          placeholderHint: 'Click to add title',
        ),
      );
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 120,
          y: 260,
          width: 560,
          height: 70,
          text: '',
          fontSize: 32,
          isPlaceholder: true,
          placeholderHint: 'Click to add subtitle',
        ),
      );
    } else if (layout == SlideLayoutType.titleAndContent) {
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 50,
          y: 40,
          width: 700,
          height: 60,
          text: '',
          fontSize: 38,
          isBold: true,
          isPlaceholder: true,
          placeholderHint: 'Click to add title',
        ),
      );
      defaultElements.add(
        SlideElement(
          id: uuid.v4(),
          type: SlideElementType.text,
          x: 50,
          y: 120,
          width: 700,
          height: 380,
          text: '',
          fontSize: 22,
          isPlaceholder: true,
          placeholderHint: 'Click to add text',
        ),
      );
    }

    return Slide(
      id: uuid.v4(),
      index: index,
      layout: layout,
      elements: defaultElements,
      notes: '',
    );
  }
}
