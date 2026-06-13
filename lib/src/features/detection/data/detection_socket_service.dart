import 'package:socket_io_client/socket_io_client.dart' as io;

import '../domain/detection_result.dart';

typedef DetectionResultHandler = void Function(DetectionResult result);
typedef SocketStatusHandler = void Function(bool connected);
typedef SocketErrorHandler = void Function(Object error);

class DetectionSocketService {
  DetectionSocketService({
    this.serverUrl = const String.fromEnvironment(
      'YOLO_SERVER_URL',
      defaultValue: 'http://192.168.0.111:3000',
    ),
  });

  final String serverUrl;
  io.Socket? _socket;

  void connect({
    required SocketStatusHandler onStatusChanged,
    required DetectionResultHandler onDetectionResult,
    required SocketErrorHandler onError,
  }) {
    final socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket = socket;

    socket
      ..onConnect((_) => onStatusChanged(true))
      ..onDisconnect((_) => onStatusChanged(false))
      ..on('detection-result', (payload) {
        onDetectionResult(DetectionResult.fromPayload(payload));
      })
      ..on('detection-error', (error) => onError(error ?? 'Detection error'))
      ..connect();
  }

  void sendFrame({required int frameId, required String imageDataUrl}) {
    _socket?.emit('detect-frame', {'frameId': frameId, 'image': imageDataUrl});
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
  }
}
