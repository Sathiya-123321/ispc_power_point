import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/data/models/presentation.dart';
import 'package:ispc_power_point/data/models/slide.dart';
import 'package:ispc_power_point/data/models/slide_element.dart';
import 'package:ispc_power_point/services/pptx/pptx_reader.dart';
import 'package:ispc_power_point/services/pptx/pptx_writer.dart';

void main() {
  test('table content, styles and sizes survive a PPTX round-trip', () async {
    const table = SlideElement(
      id: 'styled-table',
      type: SlideElementType.table,
      x: 70,
      y: 120,
      width: 480,
      height: 190,
      rows: 3,
      columns: 3,
      tableStyle: 'orange',
      cellTexts: [
        ['Region', 'Sales', 'Growth'],
        ['North', '120', '8%'],
        ['South', '90', '4%'],
      ],
      cellFillColors: [
        [0, 0, 0],
        [0xFFD9E2F3, 0, 0],
        [0, 0xFFE2EFDA, 0],
      ],
      cellTextColors: [
        [0, 0, 0],
        [0xFFC43E1C, 0, 0],
        [0, 0, 0xFF2E7D52],
      ],
      cellFontSizes: [
        [18, 0, 0],
        [0, 14, 0],
        [0, 0, 12],
      ],
      cellAlignments: [
        ['left', 'center', 'right'],
        ['', '', ''],
        ['center', '', ''],
      ],
      tableColumnWeights: [1.6, 0.8, 1.2],
      tableRowWeights: [1.4, 1, 0.7],
    );

    final presentation = Presentation(
      id: 'table-test',
      title: 'Table metadata',
      slides: const [
        Slide(id: 'table-slide', index: 0, elements: [table]),
      ],
    );

    final bytes = await writePptx(presentation);
    final reopened = await PptxReader().readPptxBytes(
      bytes,
      title: 'Table metadata',
    );

    expect(reopened.slides, hasLength(1));
    final element = reopened.slides.single.elements.single;
    expect(element.id, 'styled-table');
    expect(element.type, SlideElementType.table);
    expect(element.rows, 3);
    expect(element.columns, 3);
    expect(element.tableStyle, 'orange');
    expect(element.cellTexts[0], ['Region', 'Sales', 'Growth']);
    expect(element.cellTexts[2], ['South', '90', '4%']);
    expect(element.cellFillColors[1][0], 0xFFD9E2F3);
    expect(element.cellFillColors[2][1], 0xFFE2EFDA);
    expect(element.cellFillColors[0][0], 0);
    expect(element.cellTextColors[1][0], 0xFFC43E1C);
    expect(element.cellTextColors[2][2], 0xFF2E7D52);
    expect(element.cellFontSizes[0][0], 18);
    expect(element.cellFontSizes[2][2], 12);
    expect(element.cellAlignments[0], ['left', 'center', 'right']);
    expect(element.cellAlignments[2][0], 'center');
    expect(element.tableColumnWeights, [1.6, 0.8, 1.2]);
    expect(element.tableRowWeights, [1.4, 1.0, 0.7]);
  });
}
