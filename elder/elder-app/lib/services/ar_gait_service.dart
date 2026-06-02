import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';

class ArGaitService {
  CameraController? _cameraController;
  late PoseDetector _poseDetector;
  bool _isProcessing = false;
  final StreamController<List<dynamic>> _poseStreamController =
      StreamController<List<dynamic>>();

  // 初始化相机
  Future<void> initializeCamera() async {
    // 请求相机权限
    final permissionStatus = await Permission.camera.request();
    if (permissionStatus != PermissionStatus.granted) {
      throw Exception('Camera permission denied');
    }

    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.high,
    );

    await _cameraController?.initialize();

    // 初始化姿态检测器
    _poseDetector = PoseDetector(
        options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
    ));
  }

  // 获取相机控制器
  CameraController? get cameraController => _cameraController;

  // 获取姿态流
  Stream<List<dynamic>> get poseStream => _poseStreamController.stream;

  // 开始姿态检测
  void startPoseDetection() {
    _isProcessing = true;
    _cameraController?.startImageStream((CameraImage image) {
      _processCameraImage(image);
    });
  }

  // 停止姿态检测
  void stopPoseDetection() {
    _isProcessing = false;
    _cameraController?.stopImageStream();
  }

  // 处理相机图像
  Future<void> _processCameraImage(CameraImage image) async {
    if (!_isProcessing) return;

    // 使用异步处理，避免阻塞主线程
    Future.microtask(() async {
      try {
        final inputImage = _convertCameraImage(image);
        if (inputImage != null) {
          // 使用真实的姿态检测
          final poses = await _poseDetector.processImage(inputImage);

          if (poses.isNotEmpty) {
            final pose = poses.first;
            final poseLandmarks = _extractLandmarks(pose);
            _poseStreamController.add(poseLandmarks);
          }
        }
      } catch (e) {
        // 生产环境中应使用专业日志系统
      }
    });
  }

  // 转换相机图像为 InputImage
  InputImage? _convertCameraImage(CameraImage image) {
    try {
      final camera = _cameraController?.description;
      if (camera == null) return null;

      final rotation =
          InputImageRotationValue.fromRawValue(camera.sensorOrientation);
      if (rotation == null) return null;

      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null) return null;

      final plane = image.planes.first;

      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  // 提取姿态关键点
  List<dynamic> _extractLandmarks(Pose pose) {
    final landmarks = <dynamic>[];

    // 映射到17个关键点
    final landmarkMap = [
      PoseLandmarkType.nose, // 0: 鼻子
      PoseLandmarkType.leftEye, // 1: 左眼
      PoseLandmarkType.rightEye, // 2: 右眼
      PoseLandmarkType.leftEar, // 3: 左耳
      PoseLandmarkType.rightEar, // 4: 右耳
      PoseLandmarkType.leftShoulder, // 5: 左肩
      PoseLandmarkType.rightShoulder, // 6: 右肩
      PoseLandmarkType.leftElbow, // 7: 左肘
      PoseLandmarkType.rightElbow, // 8: 右肘
      PoseLandmarkType.leftWrist, // 9: 左手腕
      PoseLandmarkType.rightWrist, // 10: 右手腕
      PoseLandmarkType.leftHip, // 11: 左髋
      PoseLandmarkType.rightHip, // 12: 右髋
      PoseLandmarkType.leftKnee, // 13: 左膝
      PoseLandmarkType.rightKnee, // 14: 右膝
      PoseLandmarkType.leftAnkle, // 15: 左脚踝
      PoseLandmarkType.rightAnkle, // 16: 右脚踝
    ];

    for (final landmarkType in landmarkMap) {
      final landmark = pose.landmarks[landmarkType];
      if (landmark != null) {
        landmarks.add({
          'x': landmark.x,
          'y': landmark.y,
          'z': landmark.z,
        });
      } else {
        landmarks.add({
          'x': 0.0,
          'y': 0.0,
          'z': 0.0,
        });
      }
    }

    return landmarks;
  }

  // 绘制骨骼
  void drawSkeleton(Canvas canvas, Size size, List<dynamic> landmarks) {
    if (landmarks.isEmpty) return;

    // 连接关键点的骨骼
    const connections = [
      [0, 1], [0, 2], [1, 3], [2, 4], // 头部
      [0, 5], [0, 6], [5, 6], // 肩膀
      [5, 7], [7, 9], // 左臂
      [6, 8], [8, 10], // 右臂
      [5, 11], [6, 12], [11, 12], // 躯干
      [11, 13], [13, 15], // 左腿
      [12, 14], [14, 16], // 右腿
    ];

    // 绘制骨骼连接线
    for (final connection in connections) {
      if (connection[0] < landmarks.length &&
          connection[1] < landmarks.length) {
        final start = landmarks[connection[0]];
        final end = landmarks[connection[1]];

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

    // 绘制关键点
    for (final landmark in landmarks) {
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

  // 分析步态异常
  Map<String, dynamic> analyzeGaitAnomalies(List<dynamic> landmarks) {
    // 基于真实姿态数据的步态异常分析
    final abnormalities = <String>[];

    if (landmarks.length >= 17) {
      // 分析左右腿对称性
      final leftHip = landmarks[11];
      final rightHip = landmarks[12];
      final leftKnee = landmarks[13];
      final rightKnee = landmarks[14];
      final leftAnkle = landmarks[15];
      final rightAnkle = landmarks[16];

      // 计算腿长差异
      final leftLegLength = _calculateDistance(leftHip, leftKnee) +
          _calculateDistance(leftKnee, leftAnkle);
      final rightLegLength = _calculateDistance(rightHip, rightKnee) +
          _calculateDistance(rightKnee, rightAnkle);

      if ((leftLegLength - rightLegLength).abs() > 0.05) {
        abnormalities.add('双腿长度差异明显');
      }

      // 分析身体倾斜
      final leftShoulder = landmarks[5];
      final rightShoulder = landmarks[6];
      if ((leftShoulder['y'] - rightShoulder['y']).abs() > 0.03) {
        abnormalities.add('身体存在倾斜');
      }
    }

    // 计算风险评分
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

  // 计算两点之间的距离
  double _calculateDistance(
      Map<String, dynamic> point1, Map<String, dynamic> point2) {
    final dx = point1['x'] - point2['x'];
    final dy = point1['y'] - point2['y'];
    return (dx * dx + dy * dy).sqrt();
  }

  // 销毁服务
  void dispose() {
    _cameraController?.dispose();
    _poseDetector.close();
    _poseStreamController.close();
  }
}
