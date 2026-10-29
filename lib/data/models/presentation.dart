import 'slide.dart';

class Presentation {
  final String id;
  final String title;
  final List<Slide> slides;

  const Presentation({
    required this.id,
    required this.title,
    this.slides = const [],
  });

  Presentation copyWith({
    String? id,
    String? title,
    List<Slide>? slides,
  }) {
    return Presentation(
      id: id ?? this.id,
      title: title ?? this.title,
      slides: slides ?? this.slides,
    );
  }
}
