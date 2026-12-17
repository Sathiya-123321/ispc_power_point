import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';

/// Human-readable object name shared by the Animation Pane, Trigger dialog and
/// Animation Painter status messages.
String animationObjectName(Slide slide, String elementId) {
  final index = slide.elements.indexWhere((element) => element.id == elementId);
  if (index < 0) return 'Missing object';
  final element = slide.elements[index];
  final base = switch (element.type) {
    SlideElementType.text =>
      element.text.trim().isNotEmpty
          ? _short(element.text.trim())
          : (element.isPlaceholder && element.placeholderHint.isNotEmpty
                ? element.placeholderHint
                : 'Text Box'),
    SlideElementType.shape =>
      element.text.trim().isNotEmpty ? _short(element.text.trim()) : 'Shape',
    SlideElementType.image => 'Picture',
    SlideElementType.table => 'Table',
    SlideElementType.chart => 'Chart',
    SlideElementType.smartart => 'SmartArt',
    SlideElementType.icon => 'Icon',
    SlideElementType.audio => 'Audio',
    SlideElementType.video => 'Video',
    SlideElementType.model3d => '3D Model',
    SlideElementType.zoom => 'Zoom',
  };
  return '$base ${index + 1}';
}

String _short(String text) {
  final singleLine = text.replaceAll(RegExp(r'\s+'), ' ');
  return singleLine.length <= 22
      ? singleLine
      : '${singleLine.substring(0, 19)}...';
}
