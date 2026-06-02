import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../services/gait_analyzer.dart';
import '../../services/data_storage.dart';

class PoseDetectorPage extends StatefulWidget {
  const PoseDetectorPage({Key? key}) : super(key: key);

  @override
  _PoseDetectorPageState createState() => _PoseDetectorPageState();
}

class _PoseDetectorPageState extends State<PoseDetectorPage> {
  CameraController? _cameraController;
  late Future<void> _initializeControllerFuture;
  late PoseDetector _poseDetector;
  List<Pose> _poses = [];
  List<dynamic> _landmarks = [];
  bool _isProcessing = false;
  Timer? _processingTimer;
  final DataStorage _dataStorage = DataStorage();
  late GaitAnalyzer _gaitAnalyzer;

  bool _hasWarningShownToday = false;
  int _warningCountToday = 0;
  final List<double> _recentRiskProbabilities = [];
  static const int _maxRecentRisks = 3;
  static const double _warningThreshold = 0.7;

  String _gaitStatus = '正常';
  double _confidence = 0.0;
  bool _isAbnormal = false;
  final List<double> _recentResults = [0.2, 0.3, 0.25, 0.15, 0.18];

  // 步态指标
  double _stepLength = 0.0;
  double _stepFrequency = 0.0;
  double _symmetry = 100.0;
  double _armSwing = 0.0;
  bool _isDetecting = false;

  @override
  void initState() {
    super.initState();
    // 立即初始化 _initializeControllerFuture
    _initializeControllerFuture = _initServices();
  }

  Future<void> _initServices() async {
    try {
      await _dataStorage.initialize();
      await _initCamera();
      await _initPoseDetector();
      _initGaitAnalyzer();
      _warningCountToday = await _dataStorage.getWarningCountToday();
    } catch (e) {
      print('初始化服务错误: $e');
    }
  }

  Future<void> _initCamera() async {
    try {
      // 请求相机权限
      final permissionStatus = await Permission.camera.request();
      if (permissionStatus != PermissionStatus.granted) {
        print('相机权限被拒绝');
        return;
      }

      // 获取可用相机
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        print('没有可用的相机');
        return;
      }

      // 选择后置相机
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      // 初始化相机控制器
      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium, // 使用中等分辨率以减少处理负担
      );

      // 初始化相机
      await _cameraController!.initialize();

      // 启动图像流
      _cameraController!.startImageStream((CameraImage image) {
        _processCameraImage(image);
      });
    } catch (e) {
      print('相机初始化错误: $e');
    }
  }

  Future<void> _initPoseDetector() async {
    final options = PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
    );
    _poseDetector = PoseDetector(options: options);
  }

  void _initGaitAnalyzer() {
    _gaitAnalyzer = GaitAnalyzer();
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing || _cameraController == null) return;

    _isProcessing = true;
    try {
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }

      final poses = await _poseDetector.processImage(inputImage);

      if (poses.isNotEmpty) {
        _poses = poses;
        final pose = poses.first;

        _landmarks = _extractLandmarks(pose);

        if (_landmarks.length >= 17) {
          // 只需要17个关键点就可以进行基本的步态分析
          setState(() {
            _isDetecting = true;
          });

          // 添加帧到步态分析器
          _gaitAnalyzer.addFrame(_landmarks);

          // 检查是否需要刷新UI
          if (_gaitAnalyzer.shouldRefreshUI()) {
            // 获取步态指标
            final metrics = _gaitAnalyzer.getGaitMetrics();
            setState(() {
              _stepLength = metrics['stepLength'] ?? 0.0;
              _stepFrequency = metrics['stepFrequency'] ?? 0.0;
              _symmetry = metrics['symmetry'] ?? 100.0;
              _armSwing = metrics['armSwing'] ?? 0.0;
            });
          }

          try {
            final result = await _gaitAnalyzer.processLandmarks(_landmarks);
            setState(() {
              _isAbnormal = result.isAbnormal;
              _confidence = result.confidence;
              _gaitStatus = result.isAbnormal ? '异常' : '正常';
              _recentResults.clear();
              _recentResults.addAll(result.recentResults);
            });

            _onGaitResult(result.confidence, result.isAbnormal);
          } catch (e) {
            print('步态分析错误: $e');
          }
        } else {
          setState(() {
            _isDetecting = false;
          });
        }
      } else {
        setState(() {
          _isDetecting = false;
        });
      }
    } catch (e) {
      print('处理相机图像错误: $e');
      setState(() {
        _isDetecting = false;
      });
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _convertCameraImage(CameraImage image) {
    try {
      // 确保图像格式正确
      if (image.format.raw == null || image.planes.isEmpty) {
        print('无效的相机图像格式');
        return null;
      }

      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null) {
        print('不支持的图像格式');
        return null;
      }

      final plane = image.planes[0];
      if (plane.bytes.isEmpty) {
        print('无效的图像数据');
        return null;
      }

      // 确保尺寸有效
      if (image.width <= 0 || image.height <= 0) {
        print('无效的图像尺寸');
        return null;
      }

      // 确保 bytesPerRow 有效
      if (plane.bytesPerRow <= 0) {
        print('无效的 bytesPerRow');
        return null;
      }

      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotation.rotation0deg,
          format: format,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    } catch (e) {
      print('转换相机图像错误: $e');
      return null;
    }
  }

  List<dynamic> _extractLandmarks(Pose pose) {
    final landmarks = <dynamic>[];
    for (final landmark in pose.landmarks.values) {
      landmarks.add({
        'x': landmark.x,
        'y': landmark.y,
        'z': landmark.z,
      });
    }
    return landmarks;
  }

  void _onGaitResult(double riskProbability, bool isAbnormal) async {
    _recentRiskProbabilities.add(riskProbability);
    if (_recentRiskProbabilities.length > _maxRecentRisks) {
      _recentRiskProbabilities.removeAt(0);
    }

    final averageRisk = _recentRiskProbabilities.reduce((a, b) => a + b) /
        _recentRiskProbabilities.length;

    if (averageRisk > _warningThreshold && !_hasWarningShownToday) {
      _hasWarningShownToday = true;
      _warningCountToday++;
      await _dataStorage.incrementWarningCount();

      if (_warningCountToday <= 3) {
        _showWarningDialog('步态异常', '检测到您的步态异常，建议咨询医生。');
      }
    }

    await _dataStorage.saveGaitRecord(
      GaitRecord(
        riskProbability: averageRisk,
        isAbnormal: isAbnormal,
        timestamp: DateTime.now(),
      ),
    );
  }

  void _showWarningDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // 释放资源
    _cameraController?.dispose();
    _poseDetector.close();
    _processingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('步态分析'),
        backgroundColor: Colors.deepPurple,
      ),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            if (snapshot.hasError) {
              // 显示错误信息
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.red),
                    const SizedBox(height: 20),
                    const Text('初始化失败'),
                    const SizedBox(height: 10),
                    Text('错误: ${snapshot.error}'),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _initializeControllerFuture = _initServices();
                        });
                      },
                      child: const Text('重试'),
                    ),
                  ],
                ),
              );
            }

            if (_cameraController == null) {
              // 相机未初始化
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.red),
                    const SizedBox(height: 20),
                    const Text('相机未初始化'),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _initializeControllerFuture = _initServices();
                        });
                      },
                      child: const Text('重试'),
                    ),
                  ],
                ),
              );
            }

            try {
              // 显示相机预览
              return Stack(
                children: [
                  CameraPreview(_cameraController!),
                  if (_landmarks.isNotEmpty)
                    CustomPaint(
                      painter: SkeletonPainter(
                        landmarks: _landmarks,
                      ),
                    ),
                  // 显示检测状态
                  Positioned(
                    top: 20,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isDetecting
                            ? Colors.green.withOpacity(0.8)
                            : Colors.red.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _isDetecting ? '正在检测' : '未检测到人体',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  // 显示步态分析结果
                  Positioned(
                    top: 70,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '步态状态: $_gaitStatus',
                                style: TextStyle(
                                  color:
                                      _isAbnormal ? Colors.red : Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '置信度: ${(_confidence * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '步幅: ${_stepLength.toStringAsFixed(2)} m',
                                style: const TextStyle(color: Colors.white),
                              ),
                              Text(
                                '步频: ${_stepFrequency.toStringAsFixed(0)} 步/分钟',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '对称性: ${_symmetry.toStringAsFixed(0)}%',
                                style: const TextStyle(color: Colors.white),
                              ),
                              Text(
                                '摆臂幅度: ${_armSwing.toStringAsFixed(2)}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                            ),
                            child: const Text('完成'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 显示提示信息
                  Positioned(
                    bottom: 120,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '请站在相机前，保持全身可见，然后开始行走',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              );
            } catch (e) {
              // 相机预览失败
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.red),
                    const SizedBox(height: 20),
                    const Text('相机预览失败'),
                    const SizedBox(height: 10),
                    Text('错误: $e'),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _initializeControllerFuture = _initServices();
                        });
                      },
                      child: const Text('重试'),
                    ),
                  ],
                ),
              );
            }
          } else {
            // 正在初始化
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  const Text('正在初始化...'),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}

class SkeletonPainter extends CustomPainter {
  final List<dynamic> landmarks;

  SkeletonPainter({required this.landmarks});

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.isEmpty) return;

    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 2.0;

    // 绘制骨骼连接
    _drawConnection(canvas, paint, 0, 1, size); // 鼻子 -> 左眼
    _drawConnection(canvas, paint, 0, 2, size); // 鼻子 -> 右眼
    _drawConnection(canvas, paint, 1, 3, size); // 左眼 -> 左耳垂
    _drawConnection(canvas, paint, 2, 4, size); // 右眼 -> 右耳垂
    _drawConnection(canvas, paint, 0, 5, size); // 鼻子 -> 左肩
    _drawConnection(canvas, paint, 0, 6, size); // 鼻子 -> 右肩
    _drawConnection(canvas, paint, 5, 7, size); // 左肩 -> 左肘
    _drawConnection(canvas, paint, 7, 9, size); // 左肘 -> 左手腕
    _drawConnection(canvas, paint, 6, 8, size); // 右肩 -> 右肘
    _drawConnection(canvas, paint, 8, 10, size); // 右肘 -> 右手腕
    _drawConnection(canvas, paint, 5, 11, size); // 左肩 -> 左臀
    _drawConnection(canvas, paint, 6, 12, size); // 右肩 -> 右臀
    _drawConnection(canvas, paint, 11, 13, size); // 左臀 -> 左膝
    _drawConnection(canvas, paint, 13, 15, size); // 左膝 -> 左脚踝
    _drawConnection(canvas, paint, 12, 14, size); // 右臀 -> 右膝
    _drawConnection(canvas, paint, 14, 16, size); // 右膝 -> 右脚踝

    // 绘制关键点
    for (final landmark in landmarks) {
      final x = (landmark['x'] * size.width).clamp(0, size.width);
      final y = (landmark['y'] * size.height).clamp(0, size.height);
      canvas.drawCircle(Offset(x.toDouble(), y.toDouble()), 3.0, paint);
    }
  }

  void _drawConnection(
      Canvas canvas, Paint paint, int start, int end, Size size) {
    if (start < landmarks.length && end < landmarks.length) {
      final startLandmark = landmarks[start];
      final endLandmark = landmarks[end];
      final startX = startLandmark['x'] * size.width;
      final startY = startLandmark['y'] * size.height;
      final endX = endLandmark['x'] * size.width;
      final endY = endLandmark['y'] * size.height;
      canvas.drawLine(
        Offset(startX.toDouble(), startY.toDouble()),
        Offset(endX.toDouble(), endY.toDouble()),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
