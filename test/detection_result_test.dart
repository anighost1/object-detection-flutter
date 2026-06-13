import 'package:flutter_test/flutter_test.dart';
import 'package:object_detection/src/features/detection/domain/detection_result.dart';

void main() {
  test('parses segment payloads and ignores malformed entries', () {
    final result = DetectionResult.fromPayload({
      'detections': [
        {
          'label': 'person',
          'confidence': 0.92,
          'bbox': {'x1': 10, 'y1': 20, 'x2': 110, 'y2': 220},
          'segments': [
            [10, 20],
            [110, 20],
            [110, 220],
            [10, 220],
          ],
        },
        {
          'label': 'broken',
          'segments': [
            ['bad', 0],
            [10, 10],
            [0, 10],
          ],
        },
      ],
    });

    expect(result.detections, hasLength(1));
    expect(result.detections.first.label, 'person');
    expect(result.detections.first.confidence, 0.92);
    expect(result.detections.first.points, hasLength(4));
    expect(result.detections.first.labelAnchor?.dx, 10);
    expect(result.detections.first.labelAnchor?.dy, 20);
    expect(result.detections.first.bounds.left, 10);
    expect(result.detections.first.bounds.bottom, 220);
  });

  test('parses flat segment coordinate arrays', () {
    final result = DetectionResult.fromPayload({
      'detections': [
        {
          'label': 'car',
          'segmentation': [0, 0, 20, 0, 20, 10, 0, 10],
        },
      ],
    });

    expect(result.detections.single.label, 'car');
    expect(result.detections.single.points, hasLength(4));
  });
}
