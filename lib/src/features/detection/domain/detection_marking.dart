import 'dart:ui';

class DetectionMarking {
  const DetectionMarking({
    required this.points,
    this.labelAnchor,
    this.label = 'object',
    this.confidence = 0,
  });

  final List<Offset> points;
  final Offset? labelAnchor;
  final String label;
  final double confidence;

  Rect get bounds {
    var left = points.first.dx;
    var top = points.first.dy;
    var right = points.first.dx;
    var bottom = points.first.dy;

    for (final point in points.skip(1)) {
      if (point.dx < left) left = point.dx;
      if (point.dy < top) top = point.dy;
      if (point.dx > right) right = point.dx;
      if (point.dy > bottom) bottom = point.dy;
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  factory DetectionMarking.fromJson(Map<dynamic, dynamic> json) {
    final points = _readSegmentPoints(
      json['segment'] ??
          json['segments'] ??
          json['segmentation'] ??
          json['polygon'] ??
          json['points'] ??
          json['mask'],
    );

    if (points.length < 3) {
      throw const FormatException('A segment needs at least 3 points');
    }

    return DetectionMarking(
      points: List.unmodifiable(points),
      labelAnchor: _readLabelAnchor(json['bbox']),
      label: (json['label'] as String?)?.trim().isNotEmpty == true
          ? json['label'] as String
          : 'object',
      confidence: _readOptionalNumber(json['confidence']) ?? 0,
    );
  }

  static List<Offset> _readSegmentPoints(Object? rawSegment) {
    if (rawSegment is! List) {
      throw const FormatException('Missing segment');
    }

    if (rawSegment.isEmpty) {
      return const [];
    }

    if (rawSegment.first is num) {
      return _readFlatPoints(rawSegment);
    }

    if (rawSegment.length == 1 && rawSegment.first is List) {
      final nested = rawSegment.first as List;
      if (nested.isNotEmpty && nested.first is num) {
        return _readFlatPoints(nested);
      }
    }

    return _readNestedPoints(rawSegment);
  }

  static Offset? _readLabelAnchor(Object? rawBox) {
    if (rawBox is! Map) {
      return null;
    }

    final x = _readOptionalNumber(rawBox['x1']);
    final y = _readOptionalNumber(rawBox['y1']);
    if (x == null || y == null || !x.isFinite || !y.isFinite) {
      return null;
    }

    return Offset(x, y);
  }

  static List<Offset> _readFlatPoints(List<dynamic> values) {
    if (values.length.isOdd) {
      throw const FormatException('Flat segment points must be x/y pairs');
    }

    final points = <Offset>[];
    for (var index = 0; index < values.length; index += 2) {
      points.add(
        Offset(_readNumber(values[index]), _readNumber(values[index + 1])),
      );
    }
    return points;
  }

  static List<Offset> _readNestedPoints(List<dynamic> values) {
    final points = <Offset>[];
    for (final value in values) {
      if (value is Map) {
        points.add(Offset(_readNumber(value['x']), _readNumber(value['y'])));
        continue;
      }

      if (value is List && value.length >= 2) {
        points.add(Offset(_readNumber(value[0]), _readNumber(value[1])));
      }
    }
    return points;
  }

  static double _readNumber(Object? value) {
    final parsed = _readOptionalNumber(value);
    if (parsed == null || !parsed.isFinite) {
      throw const FormatException('Expected finite number');
    }
    return parsed;
  }

  static double? _readOptionalNumber(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }
}
