import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

class PoseLandmarkerService {
  Future<void> initialize({
    required String mode,
    required String modelPath,
    required int numPoses,
    required double minPoseDetectionConfidence,
    required double minPoseTrackingConfidence,
    required double minPosePresenceConfidence,
  }) async {}

  Future<dynamic> detect(dynamic inputImage) async {
    return [];
  }

  void close() {}
}

class MediaPipeGaitService {
  CameraController? _cameraController;
  PoseLandmarkerService? _poseLandmarker;
  bool _isProcessing = false;
  final StreamController<List<dynamic>> _poseStreamController =
      StreamController<List<dynamic>>();

  Future<void> initializeCamera() async {
    final permissionStatus = await Permission.camera.request();
    if (permissionStatus != PermissionStatus.granted) {
      throw Exception('Camera permission denied');
    }

    final cameras = await availableCameras();
    final backCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      backCamera,
      ResolutionPreset.high,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _cameraController?.initialize();
    await _initializePoseLandmarker();
  }

  Future<void> _initializePoseLandmarker() async {
    _poseLandmarker = PoseLandmarkerService();
    await _poseLandmarker?.initialize(
      mode: 'STREAM',
      modelPath: 'assets/models/pose_landmarker_lite.task',
      numPoses: 1,
      minPoseDetectionConfidence: 0.5,
      minPoseTrackingConfidence: 0.5,
      minPosePresenceConfidence: 0.5,
    );
  }

  CameraController? get cameraController => _cameraController;

  Stream<List<dynamic>> get poseStream => _poseStreamController.stream;

  void startPoseDetection() {
    _isProcessing = true;
    _cameraController?.startImageStream((CameraImage image) {
      _processCameraImage(image);
    });
  }

  void stopPoseDetection() {
    _isProcessing = false;
    _cameraController?.stopImageStream();
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (!_isProcessing || _poseLandmarker == null) return;

    Future.microtask(() async {
      try {
        final inputImage = _convertCameraImage(image);
        if (inputImage != null) {
          final result = await _poseLandmarker!.detect(inputImage);
          if (result.isNotEmpty) {
            final poseLandmarks = _extractLandmarks(result);
            _poseStreamController.add(poseLandmarks);
          }
        }
      } catch (e) {
        // Handle error gracefully
      }
    });
  }

  Map<String, dynamic>? _convertCameraImage(CameraImage image) {
    try {
      final camera = _cameraController?.description;
      if (camera == null) return null;

      Uint8List bytes = Uint8List(0);
      if (image.format.group == ImageFormatGroup.yuv420) {
        bytes = _concatenatePlanes(image.planes);
      } else {
        bytes = image.planes.first.bytes;
      }

      return {
        'bytes': bytes,
        'width': image.width,
        'height': image.height,
        'rotation': camera.sensorOrientation,
        'bytesPerRow': image.planes.first.bytesPerRow,
      };
    } catch (e) {
      return null;
    }
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final totalBytes = planes.fold(0, (sum, plane) => sum + plane.bytes.length);
    final concatenated = Uint8List(totalBytes);
    int offset = 0;
    for (final plane in planes) {
      concatenated.setRange(offset, offset + plane.bytes.length, plane.bytes);
      offset += plane.bytes.length;
    }
    return concatenated;
  }

  List<dynamic> _extractLandmarks(dynamic result) {
    final landmarks = <dynamic>[];

    try {
      if (result is List && result.isNotEmpty) {
        final poseLandmarks = result.first;

        if (poseLandmarks is List) {
          final landmarkIndices = [
            0,
            2,
            5,
            7,
            8,
            11,
            12,
            13,
            14,
            15,
            16,
            23,
            24,
            25,
            26,
            27,
            28,
          ];

          for (final index in landmarkIndices) {
            if (index < poseLandmarks.length) {
              final landmark = poseLandmarks[index];
              landmarks.add({
                'x': landmark['x'] ?? 0.0,
                'y': landmark['y'] ?? 0.0,
                'z': landmark['z'] ?? 0.0,
                'visibility': landmark['visibility'] ?? 0.0,
              });
            } else {
              landmarks.add({
                'x': 0.0,
                'y': 0.0,
                'z': 0.0,
                'visibility': 0.0,
              });
            }
          }
        }
      }
    } catch (e) {
      // Handle parsing error
    }

    return landmarks;
  }

  void drawSkeleton(Canvas canvas, Size size, List<dynamic> landmarks) {
    if (landmarks.isEmpty) return;

    const connections = [
      [0, 1], [0, 2], [1, 3], [2, 4],
      [0, 5], [0, 6], [5, 6],
      [5, 7], [7, 9],
      [6, 8], [8, 10],
      [5, 11], [6, 12], [11, 12],
      [11, 13], [13, 15],
      [12, 14], [14, 16],
    ];

    for (final connection in connections) {
      if (connection[0] < landmarks.length &&
          connection[1] < landmarks.length) {
        final start = landmarks[connection[0]];
        final end = landmarks[connection[1]];

        if (start['visibility'] > 0.5 && end['visibility'] > 0.5) {
          final startX = start['x'] * size.width;
          final startY = start['y'] * size.height;
          final endX = end['x'] * size.width;
          final endY = end['y'] * size.height;

          canvas.drawLine(
            Offset(startX, startY),
            Offset(endX, endY),
            Paint()
              ..color = Colors.green
              ..strokeWidth = 3.0
              ..strokeCap = StrokeCap.round,
          );
        }
      }
    }

    for (final landmark in landmarks) {
      if (landmark['visibility'] > 0.5) {
        final x = landmark['x'] * size.width;
        final y = landmark['y'] * size.height;

        canvas.drawCircle(
          Offset(x, y),
          5.0,
          Paint()
            ..color = Colors.red
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  Map<String, dynamic> analyzeGaitAnomalies(List<dynamic> landmarks) {
    final abnormalities = <String>[];

    if (landmarks.length >= 17) {
      final leftHip = landmarks[11];
      final rightHip = landmarks[12];
      final leftKnee = landmarks[13];
      final rightKnee = landmarks[14];
      final leftAnkle = landmarks[15];
      final rightAnkle = landmarks[16];

      final leftLegLength = _calculateDistance(leftHip, leftKnee) +
          _calculateDistance(leftKnee, leftAnkle);
      final rightLegLength = _calculateDistance(rightHip, rightKnee) +
          _calculateDistance(rightKnee, rightAnkle);

      if ((leftLegLength - rightLegLength).abs() > 0.05) {
        abnormalities.add('双腿长度差异明显');
      }

      final leftShoulder = landmarks[5];
      final rightShoulder = landmarks[6];
      if ((leftShoulder['y'] - rightShoulder['y']).abs() > 0.03) {
        abnormalities.add('身体存在倾斜');
      }
    }

    int riskScore = 0;
    if (abnormalities.length >= 2) {
      riskScore = 75;
    } else if (abnormalities.isNotEmpty) {
      riskScore = 50;
    } else {
      riskScore = 20;
    }

    return {
      'abnormalities': abnormalities,
      'riskScore': riskScore,
    };
  }

  double _calculateDistance(
      Map<String, dynamic> point1, Map<String, dynamic> point2) {
    final dx = point1['x'] - point2['x'];
    final dy = point1['y'] - point2['y'];
    return (dx * dx + dy * dy).sqrt();
  }

  void dispose() {
    _cameraController?.dispose();
    _poseLandmarker?.close();
    _poseStreamController.close();
  }
}