import 'dart:async';
import 'dart:math';
import 'package:elder_app/models/gait_model.dart';

class GaitFusionService {
  static const int MAX_POSE_FRAMES = 100;
  static const int MAX_SENSOR_DATA = 1000;
  static const int ANALYSIS_POSE_FRAMES = 50;
  static const int ANALYSIS_SENSOR_DATA = 500;

  List<dynamic> _poseData = [];
  List<SensorData> _sensorData = [];
  StreamController<GaitAnalysisResult>? _fusionStreamController;

  void addPoseData(List<dynamic> poseData) {
    _poseData.add(poseData);
    if (_poseData.length > MAX_POSE_FRAMES) {
      _poseData.removeAt(0);
    }
  }

  void addSensorData(SensorData sensorData) {
    _sensorData.add(sensorData);
    if (_sensorData.length > MAX_SENSOR_DATA) {
      _sensorData.removeAt(0);
    }
  }

  Future<GaitAnalysisResult> fuseAndAnalyze() async {
    if (_poseData.isEmpty || _sensorData.isEmpty) {
      throw Exception('Insufficient data for fusion');
    }

    return Future.microtask(() {
      final recentPoseData = _poseData.length > ANALYSIS_POSE_FRAMES 
          ? _poseData.sublist(_poseData.length - ANALYSIS_POSE_FRAMES) 
          : _poseData;
      final poseFeatures = _extractPoseFeatures(recentPoseData);
      
      final recentSensorData = _sensorData.length > ANALYSIS_SENSOR_DATA 
          ? _sensorData.sublist(_sensorData.length - ANALYSIS_SENSOR_DATA) 
          : _sensorData;
      final sensorFeatures = _extractSensorFeatures(recentSensorData);

      final fusedFeatures = _fuseFeatures(poseFeatures, sensorFeatures);
      final result = _analyzeFusedFeatures(fusedFeatures);

      return result;
    });
  }

  Map<String, double> _extractPoseFeatures(List<dynamic> poseData) {
    if (poseData.isEmpty) return {};

    final features = <String, double>{};
    double avgLeftLegLength = 0;
    double avgRightLegLength = 0;
    double avgTorsoTilt = 0;
    int validLegFrames = 0;
    int validTiltFrames = 0;

    // 单次遍历提取所有姿态特征
    for (final landmarks in poseData) {
      if (landmarks.length >= 17) {
        final leftHip = landmarks[11];
        final rightHip = landmarks[12];
        final leftKnee = landmarks[13];
        final rightKnee = landmarks[14];
        final leftAnkle = landmarks[15];
        final rightAnkle = landmarks[16];

        final leftLegLength = _calculateDistance(leftHip, leftKnee) + _calculateDistance(leftKnee, leftAnkle);
        final rightLegLength = _calculateDistance(rightHip, rightKnee) + _calculateDistance(rightKnee, rightAnkle);

        avgLeftLegLength += leftLegLength;
        avgRightLegLength += rightLegLength;
        validLegFrames++;
      }

      if (landmarks.length >= 13) {
        final leftShoulder = landmarks[5];
        final rightShoulder = landmarks[6];
        final leftHip = landmarks[11];
        final rightHip = landmarks[12];

        final shoulderTilt = (leftShoulder['y'] - rightShoulder['y']).abs();
        final hipTilt = (leftHip['y'] - rightHip['y']).abs();
        avgTorsoTilt += (shoulderTilt + hipTilt) / 2;
        validTiltFrames++;
      }
    }

    if (validLegFrames > 0) {
      avgLeftLegLength /= validLegFrames;
      avgRightLegLength /= validLegFrames;
      features['leftLegLength'] = avgLeftLegLength;
      features['rightLegLength'] = avgRightLegLength;
      features['legLengthRatio'] = avgLeftLegLength / avgRightLegLength;
    }

    if (validTiltFrames > 0) {
      avgTorsoTilt /= validTiltFrames;
      features['torsoTilt'] = avgTorsoTilt;
    }

    return features;
  }

  Map<String, double> _extractSensorFeatures(List<SensorData> sensorData) {
    if (sensorData.isEmpty) return {};

    final features = <String, double>{};
    final length = sensorData.length;

    // 单次遍历计算所有均值
    double accXMean = 0, accYMean = 0, accZMean = 0;
    double gyroXMean = 0, gyroYMean = 0, gyroZMean = 0;

    for (final data in sensorData) {
      accXMean += data.accelerometerX;
      accYMean += data.accelerometerY;
      accZMean += data.accelerometerZ;
      gyroXMean += data.gyroscopeX;
      gyroYMean += data.gyroscopeY;
      gyroZMean += data.gyroscopeZ;
    }

    accXMean /= length;
    accYMean /= length;
    accZMean /= length;
    gyroXMean /= length;
    gyroYMean /= length;
    gyroZMean /= length;

    // 单次遍历计算所有方差
    double accXVariance = 0, accYVariance = 0, accZVariance = 0;
    double gyroXVariance = 0, gyroYVariance = 0, gyroZVariance = 0;

    for (final data in sensorData) {
      final dx = data.accelerometerX - accXMean;
      final dy = data.accelerometerY - accYMean;
      final dz = data.accelerometerZ - accZMean;
      accXVariance += dx * dx;
      accYVariance += dy * dy;
      accZVariance += dz * dz;

      final gx = data.gyroscopeX - gyroXMean;
      final gy = data.gyroscopeY - gyroYMean;
      final gz = data.gyroscopeZ - gyroZMean;
      gyroXVariance += gx * gx;
      gyroYVariance += gy * gy;
      gyroZVariance += gz * gz;
    }

    // 使用 Dart 内置的 sqrt 函数
    features['accXStd'] = sqrt(accXVariance / length);
    features['accYStd'] = sqrt(accYVariance / length);
    features['accZStd'] = sqrt(accZVariance / length);
    features['gyroXStd'] = sqrt(gyroXVariance / length);
    features['gyroYStd'] = sqrt(gyroYVariance / length);
    features['gyroZStd'] = sqrt(gyroZVariance / length);

    // 计算加速度 magnitude 和步频
    final magnitudes = List<double>.generate(length, (i) {
      final item = sensorData[i];
      return sqrt(
        item.accelerometerX * item.accelerometerX +
        item.accelerometerY * item.accelerometerY +
        item.accelerometerZ * item.accelerometerZ,
      );
    });

    final stepCount = _countSteps(magnitudes);
    final duration = (sensorData.last.timestamp - sensorData.first.timestamp) / 1000.0;
    features['stepFrequency'] = duration > 0 ? (stepCount / duration) * 60 : 0.0;

    return features;
  }

  Map<String, double> _fuseFeatures(Map<String, double> poseFeatures, Map<String, double> sensorFeatures) {
    final fusedFeatures = <String, double>{};

    if (sensorFeatures.containsKey('stepFrequency')) {
      fusedFeatures['stepFrequency'] = sensorFeatures['stepFrequency']!;
    }
    if (poseFeatures.containsKey('legLengthRatio')) {
      fusedFeatures['legLengthRatio'] = poseFeatures['legLengthRatio']!;
    }
    if (poseFeatures.containsKey('torsoTilt')) {
      fusedFeatures['torsoTilt'] = poseFeatures['torsoTilt']!;
    }
    if (sensorFeatures.containsKey('accZStd')) {
      fusedFeatures['stepLengthEstimate'] = sensorFeatures['accZStd']! * 100;
    }
    if (sensorFeatures.containsKey('gyroYStd')) {
      fusedFeatures['armSwingEstimate'] = sensorFeatures['gyroYStd']! * 50;
    }

    return fusedFeatures;
  }

  GaitAnalysisResult _analyzeFusedFeatures(Map<String, double> fusedFeatures) {
    final stepFrequency = fusedFeatures['stepFrequency'] ?? 80.0;
    final stepLength = fusedFeatures['stepLengthEstimate'] ?? 70.0;
    final armSwing = fusedFeatures['armSwingEstimate'] ?? 40.0;
    final legLengthRatio = fusedFeatures['legLengthRatio'] ?? 1.0;
    final torsoTilt = fusedFeatures['torsoTilt'] ?? 0.0;

    final stepWidth = 10.0 + (torsoTilt * 100.0);
    final gaitCycle = stepFrequency > 0 ? 60.0 / stepFrequency : 0.0;
    final symmetry = 100.0 - ((legLengthRatio - 1.0).abs() * 100.0);

    // 检测异常
    final abnormalities = <String>[];
    if (symmetry < 85) abnormalities.add('步幅对称性异常');
    if (stepFrequency < 70) abnormalities.add('步频偏低');
    if (armSwing < 35) abnormalities.add('摆臂幅度偏小');
    if (stepWidth < 5) abnormalities.add('步宽过小');
    else if (stepWidth > 15) abnormalities.add('步宽过大');
    if (torsoTilt > 0.03) abnormalities.add('身体倾斜明显');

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

  double _calculateDistance(Map<String, dynamic> point1, Map<String, dynamic> point2) {
    final dx = (point1['x'] as num) - (point2['x'] as num);
    final dy = (point1['y'] as num) - (point2['y'] as num);
    return sqrt((dx * dx + dy * dy).toDouble());
  }

  int _countSteps(List<double> magnitudes) {
    int steps = 0;
    final threshold = 1.2;
    bool wasAboveThreshold = false;

    for (final mag in magnitudes) {
      if (mag > threshold && !wasAboveThreshold) {
        steps++;
        wasAboveThreshold = true;
      } else if (mag < threshold) {
        wasAboveThreshold = false;
      }
    }

    return steps;
  }

  Stream<GaitAnalysisResult> get fusionStream {
    if (_fusionStreamController == null) {
      _fusionStreamController = StreamController<GaitAnalysisResult>();
    }
    return _fusionStreamController!.stream;
  }

  Future<void> triggerFusionAnalysis() async {
    try {
      final result = await fuseAndAnalyze();
      _fusionStreamController?.add(result);
    } catch (e) {
      print('Error in fusion analysis: $e');
    }
  }

  void clearData() {
    _poseData.clear();
    _sensorData.clear();
  }

  void dispose() {
    _fusionStreamController?.close();
  }
}