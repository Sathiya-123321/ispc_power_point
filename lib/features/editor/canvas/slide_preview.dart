import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/icons/insert_icons.dart';
import '../../../data/models/presentation.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/ink_controller.dart';
import 'ink_overlay.dart';
import 'table_widgets.dart';

/// Wraps the rendered content of one slide element. Used by the animation
/// engine to apply opacity/clip/transform effects without duplicating the
/// slide renderer.
typedef SlideElementWrapper = Widget Function(
  SlideElement element,
  Widget content,
);

/// Lightweight, non-interactive 800×600 rendering of a slide.
/// Used by the Transition preview and the animation playback engine so the
/// ribbon never has to instantiate the full editing canvas.
class SlidePreview extends ConsumerWidget {
  final Presentation presentation;
  final Slide slide;
  final bool showPlaceholders;
  final SlideElementWrapper? elementWrapper;

  const SlidePreview({
    super.key,
    required this.presentation,
    required this.slide,
    this.showPlaceholders = true,
    this.elementWrapper,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideInk = ref.watch(hideInkProvider);
    return Container(
      width: 800,
      height: 600,
      color: slide.backgroundColor ?? presentation.slideBackground,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          if (!presentation.hideBackgroundGraphics)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 10,
              child: ColoredBox(color: presentation.themePrimary),
            ),
          ...slide.elements.map(_buildElement),
          if (!hideInk && slide.inkStrokes.isNotEmpty)
            Positioned.fill(child: SlideInkOverlay(strokes: slide.inkStrokes)),
        ],
      ),
    );
  }

  Widget _buildElement(SlideElement el) {
    Widget content = _elementContent(el);
    if (el.rotation != 0) {
      content = Transform.rotate(
        angle: el.rotation * (3.141592653589793 / 180),
        child: content,
      );
    }
    if (elementWrapper != null) {
      content = elementWrapper!(el, content);
    }
    return Positioned(
      left: el.x,
      top: el.y,
      width: el.width,
      height: el.height,
      child: content,
    );
  }

  Widget _elementContent(SlideElement el) {
    switch (el.type) {
      case SlideElementType.text:
        return _textContent(el);
      case SlideElementType.shape:
        return Container(
          alignment: _alignment(el.verticalAlignment),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: el.fillColor,
            border: Border.all(color: el.outlineColor),
            borderRadius: BorderRadius.circular(2),
          ),
          child: el.text.isEmpty
              ? null
              : Text(el.text, textAlign: el.alignment, style: _textStyle(el)),
        );
      case SlideElementType.image:
        return _imageContent(el);
      case SlideElementType.table:
        return _tableContent(el);
      case SlideElementType.chart:
        return _chartContent(el);
      case SlideElementType.smartart:
        return _smartArtContent(el);
      case SlideElementType.icon:
        final icon = insertIcons[el.iconName] ?? Icons.star_outline;
        return Icon(icon, color: el.fontColor, size: el.height * 0.8);
      case SlideElementType.audio:
      case SlideElementType.video:
        return _mediaContent(el);
      case SlideElementType.model3d:
        return _placeholderBox(
          el,
          Icons.view_in_ar_outlined,
          el.text.isEmpty ? '3D Model' : el.text,
        );
      case SlideElementType.zoom:
        return _placeholderBox(
          el,
          Icons.zoom_in_outlined,
          el.text.isEmpty ? 'Zoom' : el.text,
        );
    }
  }

  Widget _textContent(SlideElement el) {
    final hasText = el.text.isNotEmpty;
    final text = hasText
        ? el.text
        : (showPlaceholders ? el.placeholderHint : '');
    final isTitle =
        el.isPlaceholder && el.placeholderHint.toLowerCase().contains('title');
    return Container(
      alignment: isTitle ? Alignment.center : _alignment(el.verticalAlignment),
      padding: const EdgeInsets.all(4),
      child: Text(
        text,
        textAlign: el.alignment,
        style: _textStyle(el).copyWith(
          color: hasText ? el.fontColor : const Color(0xFF8A8A8A),
          fontWeight: el.isBold || isTitle
              ? FontWeight.bold
              : FontWeight.normal,
        ),
      ),
    );
  }

  TextStyle _textStyle(SlideElement el) {
    return TextStyle(
      fontFamily: el.fontFamily,
      fontSize: el.fontSize,
      fontStyle: el.isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: TextDecoration.combine([
        if (el.isUnderline) TextDecoration.underline,
        if (el.isStrikethrough) TextDecoration.lineThrough,
      ]),
      letterSpacing: el.letterSpacing,
      height: el.lineSpacing,
      color: el.fontColor,
      shadows: el.hasShadow
          ? const [
              Shadow(
                offset: Offset(1, 1),
                blurRadius: 2,
                color: Colors.black45,
              ),
            ]
          : null,
    );
  }

  Alignment _alignment(String value) => switch (value) {
    'top' => Alignment.topCenter,
    'bottom' => Alignment.bottomCenter,
    _ => Alignment.center,
  };

  Widget _imageContent(SlideElement el) {
    final path = el.imagePath;
    if (path.isEmpty) {
      return _placeholderBox(el, Icons.image_outlined, 'Image');
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            _placeholderBox(el, Icons.broken_image_outlined, 'Image'),
      );
    }
    final file = File(path);
    if (!file.existsSync()) {
      return _placeholderBox(el, Icons.broken_image_outlined, 'Image');
    }
    return Image.file(
      file,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) =>
          _placeholderBox(el, Icons.broken_image_outlined, 'Image'),
    );
  }

  Widget _tableContent(SlideElement el) {
    return SlideTable(element: el);
  }

  Widget _chartContent(SlideElement el) {
    final values = el.chartValues.isEmpty
        ? const [35.0, 60.0, 45.0, 75.0]
        : el.chartValues;
    final maxValue = values.fold<double>(1, (m, v) => v > m ? v : m);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFB7C7D9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values.map((value) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FractionallySizedBox(
                heightFactor: (value / maxValue).clamp(0.02, 1.0),
                alignment: Alignment.bottomCenter,
                child: Container(color: const Color(0xFF4472C4)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _smartArtContent(SlideElement el) {
    final steps = el.smartArtSteps.isEmpty
        ? const ['Start', 'Process', 'Finish']
        : el.smartArtSteps;
    return Row(
      children: steps.map((step) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF4472C4).withValues(alpha: 0.16),
              border: Border.all(color: const Color(0xFF2E5B9A)),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              step,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF1F3F73)),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _mediaContent(SlideElement el) {
    final isVideo = el.type == SlideElementType.video;
    return _placeholderBox(
      el,
      isVideo ? Icons.videocam_outlined : Icons.audiotrack_outlined,
      el.text.isEmpty ? (isVideo ? 'Video' : 'Audio') : el.text,
    );
  }

  Widget _placeholderBox(SlideElement el, IconData icon, String label) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1F9),
        border: Border.all(color: const Color(0xFF9DB8D6)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFF2F5F9E), size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Color(0xFF2F4A6B)),
          ),
        ],
      ),
    );
  }
}
