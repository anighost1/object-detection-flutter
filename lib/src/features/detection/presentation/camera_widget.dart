import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'detection_controller.dart';
import 'detection_painter.dart';

/// A compact, drop-in Flutter widget that mirrors the web Camera component.
/// - Shows a camera preview (or placeholder when disabled)
/// - Renders polygon outlines and labels from detection results
/// - Buttons to start/stop streaming
class CameraWidget extends StatefulWidget {
  const CameraWidget({super.key});

  @override
  State<CameraWidget> createState() => _CameraWidgetState();
}

class _CameraWidgetState extends State<CameraWidget> {
  late final DetectionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DetectionController()..initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final cameraController = _controller.cameraController;

        return Column(
          children: [
            // Preview area
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF070A12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: AspectRatio(
                  aspectRatio: _controller.previewSize.aspectRatio,
                  child: _buildPreview(cameraController),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _controller.streaming ? null : _controller.startStreaming,
                  icon: Icon(_controller.streaming ? Icons.sensors : Icons.play_arrow_rounded),
                  label: Text(_controller.streaming ? 'Streaming...' : 'Start Streaming'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _controller.streaming ? () => _controller.stopStreaming() : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop'),
                ),
                const SizedBox(width: 12),
                Row(
                  children: [
                    const Text('Use camera'),
                    const SizedBox(width: 8),
                    Switch(
                      value: _controller.useCamera,
                      onChanged: (v) => _controller.setUseCamera(v),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildPreview(CameraController? cameraController) {
    if (_controller.initializingCamera) {
      return const Center(child: CircularProgressIndicator());
    }

    if (cameraController == null || !cameraController.value.isInitialized) {
      return const SizedBox.shrink();
    }

    final previewSize = _controller.previewSize;
    final paintSourceSize = _controller.detectionSize;

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: previewSize.width,
                height: previewSize.height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_controller.useCamera) CameraPreview(cameraController) else const ColoredBox(color: Colors.black),
                    CustomPaint(
                      painter: DetectionPainter(
                        detections: _controller.detections,
                        sourceSize: paintSourceSize,
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.72),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, color: _controller.connected ? Colors.green : Colors.red, size: 10),
                              const SizedBox(width: 8),
                              Text(
                                _controller.streaming ? 'Streaming' : (_controller.connected ? 'Connected' : 'Disconnected'),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_controller.detections.isNotEmpty)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), borderRadius: BorderRadius.circular(8)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Text('${_controller.detections.length} detected', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
