import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'detection_controller.dart';
import 'detection_painter.dart';

class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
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
        return Scaffold(
          appBar: AppBar(title: const Text('YOLO Realtime Detection')),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 840;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1040),
                      child: isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _CameraPanel(_controller),
                                ),
                                const SizedBox(width: 20),
                                SizedBox(
                                  width: 300,
                                  child: _ControlPanel(_controller),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                _CameraPanel(_controller),
                                const SizedBox(height: 16),
                                _ControlPanel(_controller),
                              ],
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _CameraPanel extends StatelessWidget {
  const _CameraPanel(this.controller);

  final DetectionController controller;

  @override
  Widget build(BuildContext context) {
    final cameraController = controller.cameraController;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF070A12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A111827),
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: AspectRatio(
          aspectRatio: controller.previewSize.aspectRatio,
          child: _buildPreview(cameraController),
        ),
      ),
    );
  }

  Widget _buildPreview(CameraController? cameraController) {
    if (controller.initializingCamera) {
      return const Center(child: CircularProgressIndicator());
    }

    if (cameraController == null || !cameraController.value.isInitialized) {
      return _EmptyCameraState(
        message: controller.errorMessage ?? 'Camera is unavailable.',
      );
    }

    final previewSize = controller.previewSize;
    final paintSourceSize = controller.detectionSize;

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
                    if (controller.useCamera)
                      CameraPreview(cameraController)
                    else
                      const ColoredBox(
                        color: Colors.black,
                        child: Center(
                          child: Text(
                            'Camera disabled',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    CustomPaint(
                      painter: DetectionPainter(
                        detections: controller.detections,
                        sourceSize: paintSourceSize,
                        debug: controller.debugOverlay,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: _StatusPill(
              connected: controller.connected,
              streaming: controller.streaming,
            ),
          ),
          if (controller.detections.isNotEmpty)
            Positioned(
              right: 12,
              bottom: 12,
              child: _DetectionCount(count: controller.detections.length),
            ),
        ],
      ),
    );
  }
}

class _ControlPanel extends StatelessWidget {
  const _ControlPanel(this.controller);

  final DetectionController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Live detection',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Fast segment streaming with aligned camera coordinates.',
              style: textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 18),
            _MetricRow(
              label: 'Socket',
              value: controller.connected ? 'Connected' : 'Disconnected',
              positive: controller.connected,
            ),
            const SizedBox(height: 10),
            _MetricRow(
              label: 'Camera',
              value: controller.useCamera
                  ? (controller.cameraController?.value.isInitialized == true
                      ? 'Ready'
                      : 'Waiting')
                  : 'Disabled',
              positive: controller.useCamera &&
                  controller.cameraController?.value.isInitialized == true,
            ),
            const SizedBox(height: 10),
            _MetricRow(
              label: 'Objects',
              value: controller.detections.length.toString(),
              positive: controller.detections.isNotEmpty,
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Use camera'),
              subtitle: Text(
                controller.useCamera ? 'Preview enabled' : 'Preview disabled',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: const Color(0xFF6B7280)),
              ),
              value: controller.useCamera,
              onChanged: controller.setUseCamera,
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Debug overlay'),
              subtitle: const Text('Show grid and crosshair'),
              value: controller.debugOverlay,
              onChanged: controller.setDebugOverlay,
            ),
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 14),
              Text(
                controller.errorMessage!,
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: controller.streaming
                  ? null
                  : controller.startStreaming,
              icon: Icon(
                controller.streaming ? Icons.sensors : Icons.play_arrow_rounded,
              ),
              label: Text(
                controller.streaming ? 'Streaming...' : 'Start Streaming',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: controller.streaming
                  ? () => controller.stopStreaming()
                  : null,
              icon: const Icon(Icons.stop_rounded),
              label: const Text('Stop'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connected, required this.streaming});

  final bool connected;
  final bool streaming;

  @override
  Widget build(BuildContext context) {
    final color = connected ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, color: color, size: 10),
            const SizedBox(width: 8),
            Text(
              streaming
                  ? 'Streaming'
                  : (connected ? 'Connected' : 'Disconnected'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetectionCount extends StatelessWidget {
  const _DetectionCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(
          '$count detected',
          style: const TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    required this.positive,
  });

  final String label;
  final String value;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: positive ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _EmptyCameraState extends StatelessWidget {
  const _EmptyCameraState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_off_rounded,
              color: Colors.white70,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
