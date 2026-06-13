import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../data/frame_encoder.dart';
import '../data/detection_socket_service.dart';
import '../domain/detection_marking.dart';

class DetectionController extends ChangeNotifier {
  DetectionController({DetectionSocketService? socketService})
    : _socketService = socketService ?? DetectionSocketService();

  static const _targetFrameGap = Duration(milliseconds: 200);

  final DetectionSocketService _socketService;

  CameraController? cameraController;
  int _frameId = 0;
  int _latestRenderedFrameId = -1;
  DateTime _lastFrameSentAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isEncodingFrame = false;
  bool _disposed = false;

  bool connected = false;
  bool streaming = false;
  bool initializingCamera = true;
  bool useCamera = true;
  bool debugOverlay = false;
  String? errorMessage;
  ui.Size previewSize = const ui.Size(640, 480);
  ui.Size detectionSize = const ui.Size(640, 480);
  List<DetectionMarking> detections = const [];

  Future<void> initialize() async {
    _connectSocket();
    await _initializeCamera();
  }

  Future<void> startStreaming() async {
    final controller = cameraController;
    if (!useCamera || streaming || controller == null || !controller.value.isInitialized) {
      return;
    }

    streaming = true;
    errorMessage = null;
    notifyListeners();

    await controller.startImageStream(_handleCameraImage);
  }

  Future<void> stopStreaming() async {
    final controller = cameraController;
    if (controller?.value.isStreamingImages == true) {
      await controller?.stopImageStream();
    }

    streaming = false;
    notifyListeners();
  }

  void _connectSocket() {
    _socketService.connect(
      onStatusChanged: (value) {
        connected = value;
        notifyListeners();
      },
      onDetectionResult: (result) {
        final resultFrameId = result.frameId;
        if (resultFrameId != null && resultFrameId < _latestRenderedFrameId) {
          return;
        }

        if (resultFrameId != null) {
          _latestRenderedFrameId = resultFrameId;
        }

        detections = result.detections;
        notifyListeners();
      },
      onError: (error) {
        errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        errorMessage = 'No camera found on this device.';
        return;
      }

      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();
      cameraController = controller;
      _syncPreviewFrameSize(controller);
    } on Object catch (error) {
      errorMessage = 'Camera unavailable: $error';
    } finally {
      initializingCamera = false;
      notifyListeners();
    }
  }

  void _handleCameraImage(CameraImage image) {
    final controller = cameraController;
    final now = DateTime.now();

    if (controller == null ||
        !useCamera ||
        !streaming ||
        _disposed ||
        _isEncodingFrame ||
        now.difference(_lastFrameSentAt) < _targetFrameGap) {
      return;
    }

    _isEncodingFrame = true;
    _lastFrameSentAt = now;

    unawaited(
      _encodeAndSendFrame(image, controller.description.sensorOrientation),
    );
  }

  void setUseCamera(bool enabled) {
    if (useCamera == enabled) {
      return;
    }

    useCamera = enabled;
    if (!useCamera && streaming) {
      stopStreaming();
    }
    notifyListeners();
  }

  void setDebugOverlay(bool enabled) {
    if (debugOverlay == enabled) return;
    debugOverlay = enabled;
    notifyListeners();
  }

  Future<void> _encodeAndSendFrame(
    CameraImage image,
    int sensorOrientation,
  ) async {
    try {
      final encodedFrame = await encodeDetectionFrame(
        StreamFrame.fromCameraImage(
          image,
          sensorOrientation: sensorOrientation,
        ),
      );
      final didResize = _syncEncodedFrameSize(encodedFrame);
      final frameId = _frameId++;

      if (didResize) {
        notifyListeners();
      }

      _socketService.sendFrame(
        frameId: frameId,
        imageDataUrl: encodedFrame.dataUrl,
      );
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('Frame encode failed: $error');
      }
    } finally {
      _isEncodingFrame = false;
    }
  }

  void _syncPreviewFrameSize(CameraController controller) {
    final rawPreviewSize = controller.value.previewSize;
    if (rawPreviewSize == null) {
      return;
    }

    final orientation = controller.description.sensorOrientation % 360;
    final isRotated = orientation == 90 || orientation == 270;
    previewSize = isRotated
        ? ui.Size(rawPreviewSize.height, rawPreviewSize.width)
        : ui.Size(rawPreviewSize.width, rawPreviewSize.height);
  }

  bool _syncEncodedFrameSize(EncodedFrame frame) {
    final encodedSize = ui.Size(
      frame.width.toDouble(),
      frame.height.toDouble(),
    );
    if (encodedSize.width <= 0 || encodedSize.height <= 0) {
      return false;
    }

    if ((encodedSize.width - detectionSize.width).abs() > 0.5 ||
        (encodedSize.height - detectionSize.height).abs() > 0.5) {
      detectionSize = encodedSize;
      return true;
    }

    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    // Stop streaming synchronously by stopping the image stream immediately
    // This prevents new frames from being processed during shutdown
    if (cameraController?.value.isStreamingImages == true) {
      unawaited(cameraController?.stopImageStream());
    }
    _socketService.dispose();
    unawaited(_disposeCameraAsync());
    super.dispose();
  }

  Future<void> _disposeCameraAsync() async {
    try {
      await cameraController?.dispose();
    } on Object {
      // Ignore errors during camera disposal (e.g., if it's already disposed)
    }
  }
}
