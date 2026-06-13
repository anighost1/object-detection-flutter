import 'package:flutter/material.dart';

import '../features/detection/presentation/detection_screen.dart';
import 'theme/app_theme.dart';

class ObjectDetectionApp extends StatelessWidget {
  const ObjectDetectionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YOLO Realtime Detection',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const DetectionScreen(),
    );
  }
}
