import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/data/models/animation_effect.dart';
import 'package:ispc_power_point/data/models/presentation.dart';
import 'package:ispc_power_point/data/models/slide.dart';
import 'package:ispc_power_point/data/models/slide_element.dart';
import 'package:ispc_power_point/services/pptx/pptx_reader.dart';
import 'package:ispc_power_point/services/pptx/pptx_writer.dart';

void main() {
  test('animations and element ids survive a PPTX round-trip', () async {
    final slide = Slide(
      id: 'slide-1',
      index: 0,
      layout: SlideLayoutType.blank,
      backgroundColor: const Color(0xFFF4F7FB),
      elements: const [
        SlideElement(
          id: 'el-text',
          type: SlideElementType.text,
          x: 40,
          y: 40,
          width: 600,
          height: 100,
          text: 'Animated title',
          fontSize: 34,
          isBold: true,
        ),
        SlideElement(
          id: 'el-image',
          type: SlideElementType.image,
          x: 120,
          y: 180,
          width: 320,
          height: 220,
          imagePath: 'C:/temp/photo.png',
        ),
      ],
      animations: const [
        AnimationEffect(
          id: 'anim-1',
          elementId: 'el-text',
          type: AnimationType.fade,
          start: AnimationStart.onClick,
          durationMs: 750,
          delayMs: 250,
        ),
        AnimationEffect(
          id: 'anim-2',
          elementId: 'el-text',
          type: AnimationType.flyIn,
          option: 'right',
          start: AnimationStart.afterPrevious,
          durationMs: 600,
        ),
        AnimationEffect(
          id: 'anim-3',
          elementId: 'el-image',
          type: AnimationType.spin,
          start: AnimationStart.withPrevious,
          durationMs: 1000,
          triggerElementId: 'el-text',
        ),
      ],
    );
    final presentation = Presentation(
      id: 'presentation-1',
      title: 'Animation round-trip',
      slides: [slide],
    );

    final bytes = await PptxWriter().generatePptxBytes(presentation);
    final read = await PptxReader().readPptxBytes(
      bytes,
      title: 'Animation round-trip',
    );
    final restored = read.slides.single;

    expect(restored.id, 'slide-1');
    expect(restored.layout, SlideLayoutType.blank);
    expect(restored.backgroundColor, const Color(0xFFF4F7FB));
    expect(restored.elements.map((element) => element.id), [
      'el-text',
      'el-image',
    ]);
    expect(restored.elements.last.type, SlideElementType.image);
    expect(restored.elements.last.imagePath, 'C:/temp/photo.png');

    expect(restored.animations.length, 3);
    final fade = restored.animations[0];
    expect(fade.id, 'anim-1');
    expect(fade.elementId, 'el-text');
    expect(fade.type, AnimationType.fade);
    expect(fade.start, AnimationStart.onClick);
    expect(fade.durationMs, 750);
    expect(fade.delayMs, 250);
    expect(fade.isTriggered, isFalse);

    final fly = restored.animations[1];
    expect(fly.type, AnimationType.flyIn);
    expect(fly.option, 'right');
    expect(fly.start, AnimationStart.afterPrevious);

    final spin = restored.animations[2];
    expect(spin.elementId, 'el-image');
    expect(spin.type, AnimationType.spin);
    expect(spin.triggerElementId, 'el-text');
    expect(spin.isTriggered, isTrue);
  });
}
