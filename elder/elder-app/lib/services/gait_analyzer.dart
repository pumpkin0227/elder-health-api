import 'dart:math';

class GaitAnalyzer {
  static const int MAX_FRAMES = 100;
  static const int ANALYSIS_FRAMES = 30;
  static const int UI_REFRESH_INTERVAL = 30;
  static const double LOW_PASS_ALPHA = 0.2;
  static const double STEP_THRESHOLD = 0.1;
  static const double DOUBLE_THRESHOLD_RATIO = 1.5;
  static const int MAX_RECENT_RESULTS = 5;

  // 关键点索引常量
  static const int LEFT_ANKLE = 15;
  static const int RIGHT_ANKLE = 16;
  static const int LEFT_WRIST = 9;
  static const int RIGHT_WRIST = 10;

  List<List<dynamic>> _landmarkQueue = [];
  int _frameCount = 0;
  int _uiRefreshCounter = 0;

  // 低通滤波后的踝关节坐标
  double _leftAnkleX = 0.0;
  double _rightAnkleX = 0.0;
  double _leftAnkleY = 0.0;
  double _rightAnkleY = 0.0;

  // 步频检测
  List<double> _stepTimestamps = [];

  // 步态指标
  double _stepLength = 0.0;
  double _stepFrequency = 0.0;
  double _symmetry = 100.0;
  double _armSwing = 0.0;

  // 身高
  double _userHeight = 170.0;

  // 最近的分析结果
  List<double> _recentResults = [];

  void addFrame(List<dynamic> landmarks) {
    if (landmarks.length >= 17) {
      _landmarkQueue.add(landmarks);
      if (_landmarkQueue.length > MAX_FRAMES) {
        _landmarkQueue.removeAt(0);
      }

      _frameCount++;
      _uiRefreshCounter++;

      _updateAnkleCoordinates(landmarks);
      _detectSteps(landmarks);

      if (_landmarkQueue.length >= ANALYSIS_FRAMES) {
        _calculateGaitMetrics();
      }
    }
  }

  void _updateAnkleCoordinates(List<dynamic> landmarks) {
    double rawLeftAnkleX = landmarks[LEFT_ANKLE]['x'];
    double rawRightAnkleX = landmarks[RIGHT_ANKLE]['x'];
    double rawLeftAnkleY = landmarks[LEFT_ANKLE]['y'];
    double rawRightAnkleY = landmarks[RIGHT_ANKLE]['y'];

    _leftAnkleX = _applyLowPassFilter(_leftAnkleX, rawLeftAnkleX);
    _rightAnkleX = _applyLowPassFilter(_rightAnkleX, rawRightAnkleX);
    _leftAnkleY = _applyLowPassFilter(_leftAnkleY, rawLeftAnkleY);
    _rightAnkleY = _applyLowPassFilter(_rightAnkleY, rawRightAnkleY);
  }

  double _applyLowPassFilter(double previous, double current) {
    return previous * (1 - LOW_PASS_ALPHA) + current * LOW_PASS_ALPHA;
  }

  void _detectSteps(List<dynamic> landmarks) {
    if (_landmarkQueue.length > 2) {
      List<dynamic> prevFrame = _landmarkQueue[_landmarkQueue.length - 2];
      double leftAnkleY = landmarks[LEFT_ANKLE]['y'];
      double rightAnkleY = landmarks[RIGHT_ANKLE]['y'];
      double prevLeftAnkleY = prevFrame[LEFT_ANKLE]['y'];
      double prevRightAnkleY = prevFrame[RIGHT_ANKLE]['y'];

      if (leftAnkleY < prevLeftAnkleY && leftAnkleY < _leftAnkleY) {
        _stepTimestamps.add(DateTime.now().millisecondsSinceEpoch.toDouble());
        if (_stepTimestamps.length > 10) {
          _stepTimestamps.removeAt(0);
        }
      }

      if (rightAnkleY < prevRightAnkleY && rightAnkleY < _rightAnkleY) {
        _stepTimestamps.add(DateTime.now().millisecondsSinceEpoch.toDouble());
        if (_stepTimestamps.length > 10) {
          _stepTimestamps.removeAt(0);
        }
      }
    }
  }

  // 优化：单次遍历完成所有指标计算
  void _calculateGaitMetrics() {
    // 计算步频（基于时间戳）
    if (_stepTimestamps.length >= 2) {
      double timeDiff = (_stepTimestamps.last - _stepTimestamps.first) / 1000.0;
      int stepCount = _stepTimestamps.length - 1;
      _stepFrequency = (stepCount / timeDiff) * 60.0;
    } else {
      _stepFrequency = 0.0;
    }

    final queueLength = _landmarkQueue.length;

    // 单次遍历计算步幅、对称性和摆臂幅度
    double maxStepWidth = 0.0;
    double leftStepSum = 0.0;
    double rightStepSum = 0.0;
    double leftArmSwing = 0.0;
    double rightArmSwing = 0.0;
    int stepCount = 0;

    for (int i = 1; i < queueLength; i++) {
      List<dynamic> currentFrame = _landmarkQueue[i];
      List<dynamic> prevFrame = _landmarkQueue[i - 1];

      // 计算步幅和对称性
      double currentLeftX = currentFrame[LEFT_ANKLE]['x'];
      double currentRightX = currentFrame[RIGHT_ANKLE]['x'];
      double prevLeftX = prevFrame[LEFT_ANKLE]['x'];
      double prevRightX = prevFrame[RIGHT_ANKLE]['x'];

      double leftStep = (currentLeftX - prevLeftX).abs();
      double rightStep = (currentRightX - prevRightX).abs();

      maxStepWidth = max(maxStepWidth, max(leftStep, rightStep));
      leftStepSum += leftStep;
      rightStepSum += rightStep;

      // 计算摆臂幅度
      double leftWristX = currentFrame[LEFT_WRIST]['x'];
      double rightWristX = currentFrame[RIGHT_WRIST]['x'];
      double prevLeftWristX = prevFrame[LEFT_WRIST]['x'];
      double prevRightWristX = prevFrame[RIGHT_WRIST]['x'];

      leftArmSwing += (leftWristX - prevLeftWristX).abs();
      rightArmSwing += (rightWristX - prevRightWristX).abs();

      stepCount++;
    }

    // 更新步幅
    _stepLength = maxStepWidth * 100.0;

    // 更新对称性
    if (stepCount > 0) {
      double leftAvg = leftStepSum / stepCount;
      double rightAvg = rightStepSum / stepCount;
      if (leftAvg > 0 || rightAvg > 0) {
        _symmetry = 100.0 -
            ((leftAvg - rightAvg).abs() / max(leftAvg, rightAvg) * 100.0);
      } else {
        _symmetry = 100.0;
      }
    } else {
      _symmetry = 100.0;
    }

    // 更新摆臂幅度
    if (stepCount > 0) {
      _armSwing = (leftArmSwing + rightArmSwing) / (2 * stepCount) * 100.0;
    } else {
      _armSwing = 0.0;
    }
  }

  Future<GaitAnalysisResult> processLandmarks(List<dynamic> landmarks) async {
    double riskProbability = 0.0;
    bool isAbnormal = false;

    if (_symmetry < 80) {
      riskProbability = 0.75;
      isAbnormal = true;
    } else if (_symmetry < 90) {
      riskProbability = 0.5;
      isAbnormal = true;
    } else {
      riskProbability = 0.2;
      isAbnormal = false;
    }

    _recentResults.add(riskProbability);
    if (_recentResults.length > MAX_RECENT_RESULTS) {
      _recentResults.removeAt(0);
    }

    return GaitAnalysisResult(
      isAbnormal: isAbnormal,
      confidence: riskProbability,
      recentResults: List.from(_recentResults),
    );
  }

  void setUserHeight(double height) {
    _userHeight = height;
  }

  Map<String, double> getGaitMetrics() {
    return {
      'stepLength': _stepLength,
      'stepFrequency': _stepFrequency,
      'symmetry': _symmetry,
      'armSwing': _armSwing,
    };
  }

  bool shouldRefreshUI() {
    if (_uiRefreshCounter >= UI_REFRESH_INTERVAL) {
      _uiRefreshCounter = 0;
      return true;
    }
    return false;
  }

  void clear() {
    _landmarkQueue.clear();
    _frameCount = 0;
    _uiRefreshCounter = 0;
    _stepTimestamps.clear();
    _stepLength = 0.0;
    _stepFrequency = 0.0;
    _symmetry = 100.0;
    _armSwing = 0.0;
    _recentResults.clear();
    _leftAnkleX = 0.0;
    _rightAnkleX = 0.0;
    _leftAnkleY = 0.0;
    _rightAnkleY = 0.0;
  }
}

class GaitAnalysisResult {
  final bool isAbnormal;
  final double confidence;
  final List<double> recentResults;

  GaitAnalysisResult({
    required this.isAbnormal,
    required this.confidence,
    required this.recentResults,
  });
}
