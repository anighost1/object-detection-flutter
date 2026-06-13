import 'package:flutter/material.dart';

import '../domain/detection_marking.dart';

class DetectionPainter extends CustomPainter {
  DetectionPainter({required this.detections, required this.sourceSize});

  final List<DetectionMarking> detections;
  final Size sourceSize;

  static const _palette = <Color>[
    Color(0xFFFF4D4F),
    Color(0xFF22C55E),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFFA855F7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (sourceSize.width <= 0 || sourceSize.height <= 0) {
      return;
    }

    final scaleX = size.width / sourceSize.width;
    final scaleY = size.height / sourceSize.height;

    _drawSegmentOutlines(canvas, scaleX, scaleY);
    _drawLabels(canvas, scaleX, scaleY);
  }

  void _drawSegmentOutlines(Canvas canvas, double scaleX, double scaleY) {
    for (var index = 0; index < detections.length; index++) {
      final detection = detections[index];
      final color = _palette[index % _palette.length];
      final path = _buildSegmentPath(detection, scaleX, scaleY);

      final outlinePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      canvas.drawPath(path, outlinePaint);
    }
  }

  void _drawLabels(Canvas canvas, double scaleX, double scaleY) {
    for (var index = 0; index < detections.length; index++) {
      final detection = detections[index];
      final color = _palette[index % _palette.length];
      final anchor = detection.labelAnchor ?? detection.bounds.topLeft;
      _drawLabel(
        canvas,
        Offset(anchor.dx * scaleX, anchor.dy * scaleY),
        detection,
        color,
      );
    }
  }

  Path _buildSegmentPath(
    DetectionMarking detection,
    double scaleX,
    double scaleY,
  ) {
    final path = Path();
    final first = detection.points.first;

    path.moveTo(first.dx * scaleX, first.dy * scaleY);
    for (final point in detection.points.skip(1)) {
      path.lineTo(point.dx * scaleX, point.dy * scaleY);
    }
    path.close();

    return path;
  }

  void _drawLabel(
    Canvas canvas,
    Offset anchor,
    DetectionMarking detection,
    Color color,
  ) {
    final confidence = (detection.confidence * 100).round().clamp(0, 100);
    final text = '${detection.label} $confidence%';
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();

    final labelWidth = textPainter.width + 14;
    final labelHeight = textPainter.height + 8;
    final labelLeft = anchor.dx;
    final labelTop = (anchor.dy - labelHeight).clamp(0.0, double.infinity);
    final labelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(labelLeft, labelTop, labelWidth, labelHeight),
      const Radius.circular(6),
    );

    canvas.drawRRect(
      labelRect,
      Paint()..color = Colors.black.withValues(alpha: 0.72),
    );
    canvas.drawRect(
      Rect.fromLTWH(labelLeft, labelTop, 4, labelHeight),
      Paint()..color = color,
    );
    textPainter.paint(canvas, Offset(labelLeft + 8, labelTop + 4));
  }

  @override
  bool shouldRepaint(covariant DetectionPainter oldDelegate) {
    return detections != oldDelegate.detections ||
        sourceSize != oldDelegate.sourceSize;
  }
}
