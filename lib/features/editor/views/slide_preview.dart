import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/icons/insert_icons.dart';
import '../../../data/models/presentation.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';
import '../canvas/shape_painter.dart';
import '../canvas/table_widgets.dart';

/// Read-only rendering of a slide at its native 800×600 size.
///
/// Callers normally wrap this in a [FittedBox]; keeping the native coordinate
/// space means the preview, sorter, reading view and master previews all line
/// up exactly with the editable canvas.
class SlidePreview extends StatelessWidget {
  final Presentation presentation;
  final Slide slide;
  final bool showPlaceholders;

  const SlidePreview({
    super.key,
    required this.presentation,
    required this.slide,
    this.showPlaceholders = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 800,
      height: 600,
      decoration: BoxDecoration(
        color: slide.backgroundColor ?? presentation.slideBackground,
        borderRadius: BorderRadius.circular(1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(1.5),
        child: Stack(
          children: [
            if (!presentation.hideBackgroundGraphics) ...[
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 10,
                child: Container(color: presentation.themePrimary),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: Container(
                  color: presentation.themeSecondary.withValues(alpha: 0.55),
                ),
              ),
            ],
            for (final element in slide.elements)
              Positioned(
                left: element.x,
                top: element.y,
                width: element.width,
                height: element.height,
                child: Transform.rotate(
                  angle: element.rotation * math.pi / 180,
                  child: _element(element),
                ),
              ),
            if (slide.isHidden)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xCC555555),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: const Text(
                    'HIDDEN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _element(SlideElement element) {
    switch (element.type) {
      case SlideElementType.image:
        return _image(element);
      case SlideElementType.shape:
        return ShapePainterWidget(
          shapeType: element.text.isEmpty ? 'Rectangle' : element.text,
          color: element.fillColor,
          borderColor: element.outlineColor,
          borderWidth: 1.2,
        );
      case SlideElementType.table:
        return _table(element);
      case SlideElementType.chart:
        return _chart(element);
      case SlideElementType.smartart:
        return _smartArt(element);
      case SlideElementType.icon:
        return Center(
          child: Icon(
            insertIconFor(
              element.iconName.isEmpty ? element.text : element.iconName,
            ),
            size: math.min(element.width, element.height) * 0.6,
            color: element.fontColor,
          ),
        );
      case SlideElementType.audio:
      case SlideElementType.video:
      case SlideElementType.zoom:
      case SlideElementType.model3d:
        return _mediaTile(element);
      case SlideElementType.text:
        return _text(element);
    }
  }

  Widget _text(SlideElement element) {
    final isEmpty = element.text.trim().isEmpty;
    final isTitle =
        element.isPlaceholder &&
        element.placeholderHint.toLowerCase().contains('title') &&
        !element.placeholderHint.toLowerCase().contains('sub');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      alignment: isTitle ? Alignment.center : Alignment.topLeft,
      child: Text(
        isEmpty && showPlaceholders ? element.placeholderHint : element.text,
        textAlign: element.alignment,
        style: TextStyle(
          fontFamily: element.fontFamily,
          fontSize: element.fontSize,
          fontWeight: element.isBold ? FontWeight.bold : FontWeight.normal,
          fontStyle: element.isItalic ? FontStyle.italic : FontStyle.normal,
          decoration: TextDecoration.combine([
            if (element.isUnderline) TextDecoration.underline,
            if (element.isStrikethrough) TextDecoration.lineThrough,
          ]),
          letterSpacing: element.letterSpacing,
          height: element.lineSpacing,
          color: isEmpty ? const Color(0xFF8A8A8A) : element.fontColor,
          shadows: element.hasShadow
              ? const [Shadow(color: Color(0x55000000), blurRadius: 3)]
              : null,
        ),
      ),
    );
  }

  Widget _image(SlideElement element) {
    if (element.imagePath.isEmpty) {
      return const Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 42,
          color: Color(0xFF9AA1AD),
        ),
      );
    }
    final isNetwork =
        element.imagePath.startsWith('http://') ||
        element.imagePath.startsWith('https://');
    return Center(
      child: isNetwork
          ? Image.network(
              element.imagePath,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                size: 42,
                color: Color(0xFF9AA1AD),
              ),
            )
          : Image.file(
              File(element.imagePath),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                size: 42,
                color: Color(0xFF9AA1AD),
              ),
            ),
    );
  }

  Widget _table(SlideElement element) {
    return SlideTable(element: element);
  }

  Widget _chart(SlideElement element) {
    final values = element.chartValues.isEmpty
        ? const <double>[32, 58, 44, 76, 51]
        : element.chartValues;
    final labels = element.chartLabels.isEmpty
        ? const <String>['A', 'B', 'C', 'D', 'E']
        : element.chartLabels;
    final maxValue = values.fold<double>(1, math.max);
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(values.length, (index) {
          final ratio = (values[index] / maxValue).clamp(0.0, 1.0);
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 26,
                height: (150 * ratio).clamp(4.0, 150.0),
                decoration: BoxDecoration(
                  color: Color.lerp(
                    const Color(0xFF4472C4),
                    const Color(0xFFED7D31),
                    index / math.max(1, values.length - 1),
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                index < labels.length ? labels[index] : '',
                style: const TextStyle(fontSize: 12, color: Color(0xFF555555)),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _smartArt(SlideElement element) {
    final kind = element.text.isEmpty ? 'Process' : element.text;
    final steps = element.smartArtSteps.isEmpty
        ? const ['Start', 'Process', 'Finish']
        : element.smartArtSteps;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            kind,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2E5B9A),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE6F2),
                      border: Border.all(color: const Color(0xFF5B7FB0)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Center(
                      child: Text(
                        steps[i],
                        style: const TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 14,
                          color: Color(0xFF22364D),
                        ),
                      ),
                    ),
                  ),
                ),
                if (i < steps.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: Color(0xFF5B7FB0),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _mediaTile(SlideElement element) {
    final icon = switch (element.type) {
      SlideElementType.audio => Icons.audiotrack,
      SlideElementType.video => Icons.videocam,
      SlideElementType.zoom => Icons.zoom_in,
      _ => Icons.view_in_ar,
    };
    final label = switch (element.type) {
      SlideElementType.audio => 'Audio',
      SlideElementType.video => 'Video',
      SlideElementType.zoom => element.text.isEmpty ? 'Zoom' : element.text,
      _ => element.text.isEmpty ? '3D Model' : element.text,
    };
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE7EDF4),
        border: Border.all(color: const Color(0xFF9DB4CC)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 36, color: const Color(0xFF4472C4)),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 13,
              color: Color(0xFF22364D),
            ),
          ),
        ],
      ),
    );
  }
}
