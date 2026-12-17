import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispc_power_point/data/models/presentation.dart';
import 'package:ispc_power_point/data/models/slide.dart';
import 'package:ispc_power_point/data/models/slide_recording.dart';
import 'package:ispc_power_point/services/pptx/pptx_reader.dart';
import 'package:ispc_power_point/services/pptx/pptx_writer.dart';

void main() {
  test(
    'narration, webcam bytes and slide timings survive a PPTX round-trip',
    () async {
      final audioBytes = Uint8List.fromList(
        List<int>.generate(512, (index) => (index * 7) % 256),
      );
      final webcamBytes = Uint8List.fromList(
        List<int>.generate(768, (index) => (index * 13 + 5) % 256),
      );
      final recordedAt = DateTime(2026, 12, 1, 10, 30, 15);

      final slides = [
        Slide(
          id: 'recorded-slide',
          index: 0,
          layout: SlideLayoutType.blank,
          rehearsedDurationMs: 7300,
          recording: SlideRecording(
            audioClips: [
              RecordedMediaClip(
                bytes: audioBytes,
                extension: 'm4a',
                durationMs: 1800,
                offsetMs: 0,
              ),
              RecordedMediaClip(
                bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
                extension: 'm4a',
                durationMs: 1500,
                offsetMs: 4300,
              ),
            ],
            webcamClips: [
              RecordedMediaClip(
                bytes: webcamBytes,
                extension: 'mp4',
                durationMs: 5800,
                offsetMs: 200,
              ),
            ],
            durationMs: 7300,
            recordedAt: recordedAt,
          ),
        ),
        const Slide(
          id: 'timing-only-slide',
          index: 1,
          rehearsedDurationMs: 2400,
        ),
        const Slide(id: 'unrecorded-slide', index: 2),
      ];

      final presentation = Presentation(
        id: 'recording-test',
        title: 'Recorded deck',
        slides: slides,
      );

      final bytes = await writePptx(presentation);
      final reopened = await PptxReader().readPptxBytes(
        bytes,
        title: 'Recorded deck',
      );

      expect(reopened.slides, hasLength(3));

      final recorded = reopened.slides[0];
      expect(recorded.hasRecording, isTrue);
      expect(recorded.rehearsedDurationMs, 7300);
      expect(recorded.recording, isNotNull);
      expect(recorded.recording!.durationMs, 7300);
      expect(
        recorded.recording!.recordedAt.millisecondsSinceEpoch,
        recordedAt.millisecondsSinceEpoch,
      );

      final audio = recorded.recording!.audioClips;
      expect(audio, hasLength(2));
      expect(audio[0].bytes, orderedEquals(audioBytes));
      expect(audio[0].extension, 'm4a');
      expect(audio[0].durationMs, 1800);
      expect(audio[0].offsetMs, 0);
      expect(audio[1].bytes, orderedEquals([1, 2, 3, 4, 5]));
      expect(audio[1].durationMs, 1500);
      expect(audio[1].offsetMs, 4300);

      final webcam = recorded.recording!.webcamClips;
      expect(webcam, hasLength(1));
      expect(webcam.single.bytes, orderedEquals(webcamBytes));
      expect(webcam.single.extension, 'mp4');
      expect(webcam.single.durationMs, 5800);
      expect(webcam.single.offsetMs, 200);
      expect(recorded.recording!.byteSize, 512 + 5 + 768);

      final timingOnly = reopened.slides[1];
      expect(timingOnly.recording, isNull);
      expect(timingOnly.hasRecording, isFalse);
      expect(timingOnly.rehearsedDurationMs, 2400);

      final unrecorded = reopened.slides[2];
      expect(unrecorded.recording, isNull);
      expect(unrecorded.rehearsedDurationMs, isNull);
    },
  );
}
