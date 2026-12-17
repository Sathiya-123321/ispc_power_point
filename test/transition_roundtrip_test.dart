import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/data/models/presentation.dart';
import 'package:ispc_power_point/data/models/slide.dart';
import 'package:ispc_power_point/data/models/slide_element.dart';
import 'package:ispc_power_point/data/models/transition_effect.dart';
import 'package:ispc_power_point/services/pptx/pptx_reader.dart';
import 'package:ispc_power_point/services/pptx/pptx_writer.dart';

void main() {
  test('transitions survive a PPTX write/read round-trip', () async {
    final types = SlideTransitionType.values;
    final slides = <Slide>[];
    for (var i = 0; i < types.length; i++) {
      final type = types[i];
      slides.add(
        Slide(
          id: 'slide-$i',
          index: i,
          layout: SlideLayoutType.blank,
          elements: [
            SlideElement(
              id: 'text-$i',
              type: SlideElementType.text,
              x: 40,
              y: 40,
              width: 600,
              height: 80,
              text: 'Slide ${i + 1}',
            ),
          ],
          transition: TransitionEffect(
            type: type,
            option: type.defaultOption,
            durationMs: 400 + i * 100,
            advanceOnClick: i.isEven,
            advanceAfter: i % 3 == 0,
            advanceAfterMs: 1500 + i * 250,
            sound: switch (i % 3) {
              1 => 'Click',
              2 => 'Alert',
              _ => '',
            },
          ),
        ),
      );
    }

    final presentation = Presentation(
      id: 'transition-test',
      title: 'Transitions',
      slides: slides,
    );

    final bytes = await writePptx(presentation);
    final reopened = await PptxReader().readPptxBytes(
      bytes,
      title: 'Transitions',
    );

    expect(reopened.slides, hasLength(slides.length));
    for (var i = 0; i < slides.length; i++) {
      final expected = slides[i].transition;
      final actual = reopened.slides[i].transition;
      expect(
        actual.type,
        expected.type,
        reason: 'type for ${expected.type.name}',
      );
      expect(
        actual.option,
        expected.option,
        reason: 'option for ${expected.type.name}',
      );
      expect(
        actual.durationMs,
        expected.durationMs,
        reason: 'duration for ${expected.type.name}',
      );
      expect(
        actual.advanceOnClick,
        expected.advanceOnClick,
        reason: 'advanceOnClick for ${expected.type.name}',
      );
      expect(
        actual.advanceAfter,
        expected.advanceAfter,
        reason: 'advanceAfter for ${expected.type.name}',
      );
      expect(
        actual.advanceAfterMs,
        expected.advanceAfterMs,
        reason: 'advanceAfterMs for ${expected.type.name}',
      );
      expect(
        actual.sound,
        expected.sound,
        reason: 'sound for ${expected.type.name}',
      );
    }
  });
}
