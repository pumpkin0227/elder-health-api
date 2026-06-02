import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:elder_app/models/gait_model.dart';
import 'package:elder_app/utils/sensor_data_processor.dart';

class GaitService {
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  List<SensorData> _sensorData = [];
  Timer? _recordingTimer;
  bool _isRecording = false;
  final Duration _recordingDuration = const Duration(seconds: 10);
  StreamController<GaitAnalysisResult>? _analysisStreamController;

  // 开始步态数据采集
  Future<void> startGaitCollection() async {
    _isRecording = true;
    _sensorData.clear();

    // 订阅加速度计数据
    _accelerometerSubscription = accelerometerEvents.listen((event) {
      if (_isRecording) {
        _sensorData.add(SensorData(
          timestamp: DateTime.now().millisecondsSinceEpoch,
          accelerometerX: event.x,
          accelerometerY: event.y,
          accelerometerZ: event.z,
          gyroscopeX: 0,
          gyroscopeY: 0,
          gyroscopeZ: 0,
        ));

        // 限制数据量，避免内存占用过高
        if (_sensorData.length > 2000) {
          _sensorData.removeRange(0, _sensorData.length - 2000);
        }
      }
    });

    // 订阅陀螺仪数据
    _gyroscopeSubscription = gyroscopeEvents.listen((event) {
      if (_isRecording && _sensorData.isNotEmpty) {
        final lastIndex = _sensorData.length - 1;
        _sensorData[lastIndex] = _sensorData[lastIndex].copyWith(
          gyroscopeX: event.x,
          gyroscopeY: event.y,
          gyroscopeZ: event.z,
        );
      }
    });

    // 10秒后自动停止采集
    _recordingTimer = Timer(_recordingDuration, () {
      stopGaitCollection();
    });
  }

  // 停止步态数据采集
  Future<void> stopGaitCollection() async {
    _isRecording = false;
    await _accelerometerSubscription?.cancel();
    await _gyroscopeSubscription?.cancel();
    _recordingTimer?.cancel();

    // 采集完成后进行分析
    if (_sensorData.isNotEmpty) {
      final result = await analyzeGait();
      _analysisStreamController?.add(result);
    }
  }

  // 分析步态数据
  Future<GaitAnalysisResult> analyzeGait() async {
    if (_sensorData.isEmpty) {
      throw Exception('No gait data collected');
    }

    // 处理传感器数据
    final processor = SensorDataProcessor();
    final processedData = processor.processSensorData(_sensorData);

    // 提取特征
    final features = processor.extractFeatures(processedData);

    // 基于特征进行步态分析
    final result = _analyzeGaitFeatures(features);

    return result;
  }

  // 基于特征分析步态
  GaitAnalysisResult _analyzeGaitFeatures(Map<String, double> features) {
    // 计算步态参数
    final stepLength = 70 + (features['stepLength'] ?? 0.0);
    final stepFrequency = features['stepFrequency'] ?? 80.0;
    final symmetry = 90.0 - (features['strideVariability'] ?? 0.0) * 2.0;
    final armSwing = 40.0 + (features['armSwingAmplitude'] ?? 0.0) * 0.8;

    // 计算步宽（基于加速度数据估计）
    final stepWidth = _estimateStepWidth(_sensorData);

    // 计算步态周期
    final gaitCycle = stepFrequency > 0 ? 60.0 / stepFrequency : 0.0;

    // 检测异常
    final abnormalities = <String>[];
    if (symmetry < 85) {
      abnormalities.add('步幅对称性异常');
    }
    if (stepFrequency < 70) {
      abnormalities.add('步频偏低');
    }
    if (armSwing < 35) {
      abnormalities.add('摆臂幅度偏小');
    }
    if (stepWidth < 5) {
      abnormalities.add('步宽过小');
    } else if (stepWidth > 15) {
      abnormalities.add('步宽过大');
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

    return GaitAnalysisResult(
      stepLength: stepLength,
      stepFrequency: stepFrequency,
      stepWidth: stepWidth,
      symmetry: symmetry,
      armSwing: armSwing,
      gaitCycle: gaitCycle,
      abnormalities: abnormalities,
      riskScore: riskScore,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
  }

  // 估计步宽
  double _estimateStepWidth(List<SensorData> data) {
    // 基于左右摆动的加速度数据估计步宽
    final accelerometerXValues =
        data.map((item) => item.accelerometerX).toList();
    final accelerometerXRange = _calculateRange(accelerometerXValues);
    return accelerometerXRange * 20; // 映射到厘米
  }

  // 计算数据范围
  double _calculateRange(List<double> values) {
    if (values.isEmpty) return 0;
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    return max - min;
  }

  // 获取分析结果流
  Stream<GaitAnalysisResult> get analysisStream {
    if (_analysisStreamController == null) {
      _analysisStreamController = StreamController<GaitAnalysisResult>();
    }
    return _analysisStreamController!.stream;
  }

  // 销毁服务
  void dispose() {
    _accelerometerSubscription?.cancel();
    _gyroscopeSubscription?.cancel();
    _recordingTimer?.cancel();
    _analysisStreamController?.close();
  }
}
