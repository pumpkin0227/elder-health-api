import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:elder_app/services/mediapipe_gait_service.dart';
import 'package:elder_app/services/gait_analyzer.dart';

class MediaPipeGaitPage extends StatefulWidget {
  const MediaPipeGaitPage({Key? key}) : super(key: key);

  @override
  _MediaPipeGaitPageState createState() => _MediaPipeGaitPageState();
}

class _MediaPipeGaitPageState extends State<MediaPipeGaitPage> {
  late MediaPipeGaitService _gaitService;
  late GaitAnalyzer _gaitAnalyzer;
  bool _isInitialized = false;
  bool _isDetecting = false;
  List<dynamic> _currentLandmarks = [];
  double _confidence = 0.0;
  bool _isAbnormal = false;
  List<double> _recentResults = [];

  @override
  void initState() {
    super.initState();
    _gaitService = MediaPipeGaitService();
    _gaitAnalyzer = GaitAnalyzer();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _gaitService.initializeCamera();
      _gaitService.poseStream.listen((landmarks) {
        setState(() {
          _currentLandmarks = landmarks;
        });
        _processLandmarks(landmarks);
      });
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      print('初始化失败: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('初始化失败: $e')),
        );
      }
    }
  }

  void _processLandmarks(List<dynamic> landmarks) {
    if (_isDetecting && landmarks.length >= 17) {
      _gaitAnalyzer.addFrame(landmarks);
      
      if (_gaitAnalyzer.shouldRefreshUI()) {
        _gaitAnalyzer.processLandmarks(landmarks).then((result) {
          setState(() {
            _confidence = result.confidence;
            _isAbnormal = result.isAbnormal;
            _recentResults = result.recentResults;
          });
        });
      }
    }
  }

  void _startDetection() {
    setState(() {
      _isDetecting = true;
      _gaitAnalyzer.clear();
      _recentResults.clear();
      _confidence = 0.0;
      _isAbnormal = false;
    });
    _gaitService.startPoseDetection();
  }

  void _stopDetection() {
    setState(() {
      _isDetecting = false;
    });
    _gaitService.stopPoseDetection();
  }

  @override
  void dispose() {
    _gaitService.dispose();
    super.dispose();
  }

  Widget _buildCameraPreview() {
    final cameraController = _gaitService.cameraController;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        CameraPreview(cameraController),
        CustomPaint(
          painter: SkeletonPainter(landmarks: _currentLandmarks),
          size: MediaQuery.of(context).size,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('MediaPipe 步态检测'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: _isInitialized ? _buildCameraPreview() : 
                const Center(child: CircularProgressIndicator()),
            ),
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '检测状态',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF999999),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isDetecting ? '检测中...' : '等待开始',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _isDetecting ? Colors.green : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isAbnormal ? Colors.orange : Colors.green,
                            boxShadow: [
                              BoxShadow(
                                color: (_isAbnormal ? Colors.orange : Colors.green).withOpacity(0.3),
                                spreadRadius: 4,
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _isAbnormal ? '异常' : '正常',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${(_confidence * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '步态指标',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMetricCard('步频', _gaitAnalyzer.getGaitMetrics()['stepFrequency']?.toStringAsFixed(0) ?? '0', '步/分钟'),
                        _buildMetricCard('步幅', _gaitAnalyzer.getGaitMetrics()['stepLength']?.toStringAsFixed(1) ?? '0', 'cm'),
                        _buildMetricCard('对称性', _gaitAnalyzer.getGaitMetrics()['symmetry']?.toStringAsFixed(0) ?? '100', '%'),
                        _buildMetricCard('摆臂', _gaitAnalyzer.getGaitMetrics()['armSwing']?.toStringAsFixed(1) ?? '0', '%'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!_isDetecting)
                          ElevatedButton(
                            onPressed: _startDetection,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF5A623),
                              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text(
                              '开始检测',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        if (_isDetecting)
                          ElevatedButton(
                            onPressed: _stopDetection,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text(
                              '停止检测',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String unit) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF999999),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value $unit',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
      ],
    );
  }
}

class SkeletonPainter extends CustomPainter {
  final List<dynamic> landmarks;

  SkeletonPainter({required this.landmarks});

  @override
  void paint(Canvas canvas, Size size) {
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

    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    for (final connection in connections) {
      if (connection[0] < landmarks.length && connection[1] < landmarks.length) {
        final start = landmarks[connection[0]];
        final end = landmarks[connection[1]];

        if (start['visibility'] > 0.5 && end['visibility'] > 0.5) {
          canvas.drawLine(
            Offset(start['x'] * size.width, start['y'] * size.height),
            Offset(end['x'] * size.width, end['y'] * size.height),
            paint,
          );
        }
      }
    }

    final pointPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    for (final landmark in landmarks) {
      if (landmark['visibility'] > 0.5) {
        canvas.drawCircle(
          Offset(landmark['x'] * size.width, landmark['y'] * size.height),
          5.0,
          pointPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) {
    return oldDelegate.landmarks != landmarks;
  }
}