import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image_lib;

const _targetDetectionWidth = 640;
const _targetDetectionHeight = 480;
const _jpegQuality = 72;

class EncodedFrame {
  const EncodedFrame({
    required this.dataUrl,
    required this.width,
    required this.height,
  });

  final String dataUrl;
  final int width;
  final int height;
}

class StreamFrame {
  const StreamFrame({
    required this.width,
    required this.height,
    required this.sensorOrientation,
    required this.planes,
  });

  factory StreamFrame.fromCameraImage(
    CameraImage image, {
    required int sensorOrientation,
  }) {
    return StreamFrame(
      width: image.width,
      height: image.height,
      sensorOrientation: sensorOrientation,
      planes: image.planes
          .map(
            (plane) => StreamFramePlane(
              bytes: Uint8List.fromList(plane.bytes),
              bytesPerRow: plane.bytesPerRow,
              bytesPerPixel: plane.bytesPerPixel ?? 1,
            ),
          )
          .toList(growable: false),
    );
  }

  final int width;
  final int height;
  final int sensorOrientation;
  final List<StreamFramePlane> planes;
}

class StreamFramePlane {
  const StreamFramePlane({
    required this.bytes,
    required this.bytesPerRow,
    required this.bytesPerPixel,
  });

  final Uint8List bytes;
  final int bytesPerRow;
  final int bytesPerPixel;
}

Future<EncodedFrame> encodeDetectionFrame(StreamFrame frame) {
  return compute(_encodeDetectionFrame, frame);
}

EncodedFrame _encodeDetectionFrame(StreamFrame frame) {
  final image = _yuv420ToImage(frame);
  final rotated = _rotateForPreview(image, frame.sensorOrientation);
  final resized = (rotated.width != _targetDetectionWidth || rotated.height != _targetDetectionHeight)
      ? image_lib.copyResize(
          rotated,
          width: _targetDetectionWidth,
          height: _targetDetectionHeight,
          interpolation: image_lib.Interpolation.linear,
        )
      : rotated;
  final encoded = image_lib.encodeJpg(resized, quality: _jpegQuality);

  return EncodedFrame(
    dataUrl: 'data:image/jpeg;base64,${base64Encode(encoded)}',
    width: resized.width,
    height: resized.height,
  );
}

image_lib.Image _yuv420ToImage(StreamFrame frame) {
  final yPlane = frame.planes[0];
  final uPlane = frame.planes[1];
  final vPlane = frame.planes[2];
  final image = image_lib.Image(width: frame.width, height: frame.height);

  for (var y = 0; y < frame.height; y++) {
    for (var x = 0; x < frame.width; x++) {
      final yIndex = y * yPlane.bytesPerRow + x;
      final uvIndex =
          (y ~/ 2) * uPlane.bytesPerRow + (x ~/ 2) * uPlane.bytesPerPixel;

      final yValue = yPlane.bytes[yIndex].toDouble();
      final uValue = uPlane.bytes[uvIndex].toDouble() - 128;
      final vValue = vPlane.bytes[uvIndex].toDouble() - 128;

      final r = (yValue + 1.402 * vValue).round().clamp(0, 255);
      final g = (yValue - 0.344136 * uValue - 0.714136 * vValue).round().clamp(
        0,
        255,
      );
      final b = (yValue + 1.772 * uValue).round().clamp(0, 255);

      image.setPixelRgb(x, y, r, g, b);
    }
  }

  return image;
}

image_lib.Image _rotateForPreview(
  image_lib.Image image,
  int sensorOrientation,
) {
  final normalized = sensorOrientation % 360;
  return switch (normalized) {
    90 => image_lib.copyRotate(image, angle: 90),
    180 => image_lib.copyRotate(image, angle: 180),
    270 => image_lib.copyRotate(image, angle: 270),
    _ => image,
  };
}
