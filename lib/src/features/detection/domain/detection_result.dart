import 'detection_marking.dart';

class DetectionResult {
  const DetectionResult({required this.detections, this.frameId});

  final List<DetectionMarking> detections;
  final int? frameId;

  factory DetectionResult.empty() {
    return const DetectionResult(detections: []);
  }

  factory DetectionResult.fromPayload(Object? payload) {
    if (payload is! Map) {
      return DetectionResult.empty();
    }

    final rawDetections = payload['detections'];
    if (rawDetections is! List) {
      return DetectionResult.empty();
    }

    final detections = <DetectionMarking>[];
    for (final rawDetection in rawDetections) {
      if (rawDetection is! Map) {
        continue;
      }

      try {
        detections.add(DetectionMarking.fromJson(rawDetection));
      } on FormatException {
        continue;
      }
    }

    return DetectionResult(
      detections: detections,
      frameId: _readFrameId(payload['frameId']),
    );
  }

  static int? _readFrameId(Object? value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return null;
  }
}
