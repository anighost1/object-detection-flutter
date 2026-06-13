import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/detection_marking.dart';

class DetectionPainter extends CustomPainter {
  DetectionPainter({
    required this.detections,
    required this.sourceSize,
    this.debug = false,
  });

  final List<DetectionMarking> detections;
  final Size sourceSize;
  final bool debug;

  static const _palette = <Color>[
    Color(0xFFFF4D4F),
    Color(0xFF22C55E),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFFA855F7),
  ];

  // Caches for geometry and rendering to reduce per-frame allocations
  static final Map<int, Path> _pathCache = {};
  static final Map<String, TextPainter> _textCache = {};
  static final Map<String, _CachedLabel> _labelPictureCache = {};

  @override
  void paint(Canvas canvas, Size size) {
    if (sourceSize.width <= 0 || sourceSize.height <= 0) {
      return;
    }

    final scaleX = size.width / sourceSize.width;
    final scaleY = size.height / sourceSize.height;

    _drawSegmentOutlines(canvas, scaleX, scaleY);
    _drawLabels(canvas, scaleX, scaleY);

    if (debug) {
      _drawDebugGrid(canvas, size);
    }
  }

  void _drawSegmentOutlines(Canvas canvas, double scaleX, double scaleY) {
    // Reuse a single Paint instance for all outlines to reduce allocations.
    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = false; // disable antialias for performance

    final avgScale = (scaleX + scaleY) / 2.0;

    for (var index = 0; index < detections.length; index++) {
      final detection = detections[index];
      final color = _palette[index % _palette.length];
      final path = _buildUnscaledPath(detection);

      outlinePaint.color = color;
      // Adjust stroke width so it appears consistent after canvas.scale
      outlinePaint.strokeWidth = 2.0 / (avgScale == 0 ? 1.0 : avgScale);

      canvas.save();
      canvas.scale(scaleX, scaleY);
      canvas.drawPath(path, outlinePaint);
      canvas.restore();
    }
  }

  void _drawLabels(Canvas canvas, double scaleX, double scaleY) {
    for (var index = 0; index < detections.length; index++) {
      final detection = detections[index];
      final color = _palette[index % _palette.length];
      final anchor = detection.labelAnchor ?? detection.bounds.topLeft;
      _drawLabelWithCache(
        canvas,
        Offset(anchor.dx * scaleX, anchor.dy * scaleY),
        detection,
        color,
      );
    }
  }

  // Build or reuse an unscaled Path for the detection geometry.
  Path _buildUnscaledPath(DetectionMarking detection) {
    final key = _geometryKey(detection);
    final existing = _pathCache[key];
    if (existing != null) return existing;

    final path = Path();
    final first = detection.points.first;
    path.moveTo(first.dx, first.dy);
    for (final point in detection.points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    path.close();

    _pathCache[key] = path;
    // Keep cache bounded to avoid unbounded memory growth.
    if (_pathCache.length > 200) {
      _pathCache.clear();
    }

    return path;
  }

  int _geometryKey(DetectionMarking detection) {
    var h = detection.points.length;
    for (final p in detection.points) {
      h = h * 31 + (p.dx * 1000).toInt();
      h = h * 31 + (p.dy * 1000).toInt();
    }
    return h;
  }

  void _drawLabelWithCache(
    Canvas canvas,
    Offset anchor,
    DetectionMarking detection,
    Color color,
  ) {
    final confidence = (detection.confidence * 100).round().clamp(0, 100);
    final text = '${detection.label} $confidence%';
    final colorKey = color.hashCode;
    final cacheKey = '$text|$colorKey';

    final cached = _labelPictureCache.putIfAbsent(cacheKey, () {
      return _buildLabelPicture(text, color);
    });

    // Keep label picture cache bounded.
    if (_labelPictureCache.length > 200) {
      _labelPictureCache.clear();
    }

    // Position the label above the anchor point
    final labelTop = (anchor.dy - cached.height).clamp(0.0, double.infinity);
    final labelLeft = anchor.dx;

    canvas.save();
    canvas.translate(labelLeft, labelTop);
    canvas.drawPicture(cached.picture);
    canvas.restore();
  }

  _CachedLabel _buildLabelPicture(String text, Color color) {
    final textPainter = _textCache.putIfAbsent(text, () {
      final tp = TextPainter(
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
      );
      tp.layout();
      if (_textCache.length > 200) _textCache.clear();
      return tp;
    });

    final labelWidth = textPainter.width + 14;
    final labelHeight = textPainter.height + 8;
    final labelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, labelWidth, labelHeight),
      const Radius.circular(6),
    );

    // Record the label rendering into a Picture for reuse
    final recorder = ui.PictureRecorder();
    final recordingCanvas = Canvas(recorder);

    recordingCanvas.drawRRect(
      labelRect,
      Paint()..color = const Color.fromRGBO(0, 0, 0, 0.72),
    );
    recordingCanvas.drawRect(
      Rect.fromLTWH(0, 0, 4, labelHeight),
      Paint()..color = color,
    );
    textPainter.paint(recordingCanvas, const Offset(8, 4));

    final picture = recorder.endRecording();
    return _CachedLabel(
      picture: picture,
      width: labelWidth,
      height: labelHeight,
    );
  }

  void _drawDebugGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const step = 50.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // center crosshair
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, 6, paint..color = Colors.white24);
  }

  @override
  bool shouldRepaint(covariant DetectionPainter oldDelegate) {
    return detections != oldDelegate.detections ||
        sourceSize != oldDelegate.sourceSize ||
        debug != oldDelegate.debug;
  }
}

/// Holds a cached Picture of a label (background + text) along with dimensions.
class _CachedLabel {
  _CachedLabel({
    required this.picture,
    required this.width,
    required this.height,
  });

  final ui.Picture picture;
  final double width;
  final double height;

  void dispose() {
    picture.dispose();
  }
}
