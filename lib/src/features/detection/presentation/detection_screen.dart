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

class _ControlPanel extends StatefulWidget {
  const _ControlPanel(this.controller);

  final DetectionController controller;

  @override
  State<_ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<_ControlPanel> {
  bool _showStatus = false;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact status header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: widget.controller.streaming
                              ? Colors.green
                              : (widget.controller.connected
                                  ? Colors.orange
                                  : Colors.red),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.controller.streaming
                            ? 'Live'
                            : (widget.controller.connected ? 'Ready' : 'Idle'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 1,
                        height: 16,
                        color: Colors.grey[300],
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${widget.controller.detections.length} objects',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => setState(() => _showStatus = !_showStatus),
                      child: Icon(
                        _showStatus
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Expandable status details
            if (_showStatus) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    _CompactStatusRow(
                      label: 'Socket',
                      value: widget.controller.connected
                          ? 'Connected'
                          : 'Disconnected',
                      positive: widget.controller.connected,
                    ),
                    _CompactStatusRow(
                      label: 'Camera',
                      value: widget.controller.useCamera
                          ? (widget.controller.cameraController?.value
                                      .isInitialized ==
                                  true
                              ? 'Ready'
                              : 'Waiting')
                          : 'Disabled',
                      positive: widget.controller.useCamera &&
                          widget.controller.cameraController?.value
                                  .isInitialized ==
                              true,
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Toggles
            _CompactToggleTile(
              label: 'Camera',
              subtitle: widget.controller.useCamera
                  ? 'Preview enabled'
                  : 'Preview disabled',
              value: widget.controller.useCamera,
              onChanged: widget.controller.setUseCamera,
            ),
            const SizedBox(height: 8),
            _CompactToggleTile(
              label: 'Debug Grid',
              subtitle: widget.controller.debugOverlay
                  ? 'Grid visible'
                  : 'Grid hidden',
              value: widget.controller.debugOverlay,
              onChanged: widget.controller.setDebugOverlay,
            ),

            // Error message
            if (widget.controller.errorMessage != null) ...[
              const SizedBox(height: 12),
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
                        widget.controller.errorMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red[700],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Streaming controls
            FilledButton.icon(
              onPressed:
                  widget.controller.streaming ? null : widget.controller.startStreaming,
              icon: Icon(
                widget.controller.streaming
                    ? Icons.sensors
                    : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(
                widget.controller.streaming ? 'Streaming' : 'Start',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: widget.controller.streaming
                  ? () => widget.controller.stopStreaming()
                  : null,
              icon: const Icon(Icons.stop_rounded, size: 18),
              label: const Text('Stop'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactToggleTile extends StatelessWidget {
  const _CompactToggleTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

class _CompactStatusRow extends StatelessWidget {
  const _CompactStatusRow({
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
            fontSize: 12,
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            color:
                positive ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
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
          '$count objects',
          style: const TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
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
