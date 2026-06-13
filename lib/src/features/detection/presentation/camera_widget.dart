import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'detection_controller.dart';
import 'detection_painter.dart';

/// A compact, drop-in Flutter widget that mirrors the web Camera component.
/// - Shows a camera preview (or placeholder when disabled)
/// - Renders polygon outlines and labels from detection results
/// - Compact control bar with collapsible settings
class CameraWidget extends StatefulWidget {
  const CameraWidget({super.key});

  @override
  State<CameraWidget> createState() => _CameraWidgetState();
}

class _CameraWidgetState extends State<CameraWidget> {
  late final DetectionController _controller;
  bool _showSettings = false;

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
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF070A12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: _buildPreview(cameraController),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Control bar
            _buildControlBar(),

            // Settings panel (collapsible)
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _showSettings ? _buildSettingsPanel() : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildControlBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Main control buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 40,
                child: FilledButton.icon(
                  onPressed: _controller.streaming ? null : _controller.startStreaming,
                  icon: Icon(_controller.streaming ? Icons.sensors : Icons.play_arrow_rounded, size: 18),
                  label: Text(_controller.streaming ? 'Streaming' : 'Start'),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: _controller.streaming ? () => _controller.stopStreaming() : null,
                  icon: const Icon(Icons.stop_rounded, size: 18),
                  label: const Text('Stop'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                ),
              ),
            ],
          ),

          // Settings toggle
          SizedBox(
            height: 40,
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _showSettings = !_showSettings),
              icon: Icon(_showSettings ? Icons.expand_less : Icons.settings, size: 18),
              label: Text(_showSettings ? 'Hide' : 'Settings'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          _buildToggleTile('Camera', _controller.useCamera, _controller.setUseCamera),
          _buildToggleTile('Debug Grid', _controller.debugOverlay, _controller.setDebugOverlay),
          if (_controller.errorMessage != null)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red[300]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, size: 16, color: Colors.red[700]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _controller.errorMessage!,
                      style: TextStyle(fontSize: 12, color: Colors.red[700]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildToggleTile(String label, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        Switch(
          value: value,
          onChanged: onChanged,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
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
                        debug: _controller.debugOverlay,
                      ),
                    ),
                    // Status badge
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(0, 0, 0, 0.7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _controller.streaming ? Colors.green : (_controller.connected ? Colors.orange : Colors.red),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _controller.streaming ? 'Live' : (_controller.connected ? 'Ready' : 'Idle'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Detection count badge
                    if (_controller.detections.isNotEmpty)
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color.fromRGBO(255, 255, 255, 0.95),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Text(
                            '${_controller.detections.length} objects',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF070A12),
                            ),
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
