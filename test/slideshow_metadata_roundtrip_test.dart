import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/data/models/presentation.dart';
import 'package:ispc_power_point/data/models/slide.dart';
import 'package:ispc_power_point/data/models/slide_element.dart';
import 'package:ispc_power_point/services/pptx/pptx_reader.dart';
import 'package:ispc_power_point/services/pptx/pptx_writer.dart';

void main() {
  test(
    'hidden slides and rehearsed timings survive a PPTX round-trip',
    () async {
      final slides = [
        Slide(
          id: 'slide-hidden',
          index: 0,
          layout: SlideLayoutType.blank,
          elements: const [
            SlideElement(
              id: 'title',
              type: SlideElementType.text,
              x: 40,
              y: 40,
              width: 600,
              height: 80,
              text: 'Hidden slide',
            ),
          ],
          isHidden: true,
          rehearsedDurationMs: 2500,
        ),
        Slide(
          id: 'slide-visible',
          index: 1,
          layout: SlideLayoutType.blank,
          elements: const [
            SlideElement(
              id: 'subtitle',
              type: SlideElementType.text,
              x: 40,
              y: 140,
              width: 600,
              height: 80,
              text: 'Visible slide',
            ),
          ],
          rehearsedDurationMs: 4200,
        ),
        const Slide(id: 'slide-no-timing', index: 2),
      ];

      final presentation = Presentation(
        id: 'slideshow-test',
        title: 'Slide Show metadata',
        slides: slides,
      );

      final bytes = await writePptx(presentation);
      final reopened = await PptxReader().readPptxBytes(
        bytes,
        title: 'Slide Show metadata',
      );

      expect(reopened.slides, hasLength(3));
      expect(reopened.slides[0].id, 'slide-hidden');
      expect(reopened.slides[0].isHidden, isTrue);
      expect(reopened.slides[0].rehearsedDurationMs, 2500);
      expect(reopened.slides[0].elements.single.id, 'title');

      expect(reopened.slides[1].id, 'slide-visible');
      expect(reopened.slides[1].isHidden, isFalse);
      expect(reopened.slides[1].rehearsedDurationMs, 4200);
      expect(reopened.slides[1].elements.single.id, 'subtitle');

      expect(reopened.slides[2].rehearsedDurationMs, isNull);
    },
  );
}
