class SensorData {
  final int timestamp;
  final double accelerometerX;
  final double accelerometerY;
  final double accelerometerZ;
  final double gyroscopeX;
  final double gyroscopeY;
  final double gyroscopeZ;

  SensorData({
    required this.timestamp,
    required this.accelerometerX,
    required this.accelerometerY,
    required this.accelerometerZ,
    required this.gyroscopeX,
    required this.gyroscopeY,
    required this.gyroscopeZ,
  });

  SensorData copyWith({
    int? timestamp,
    double? accelerometerX,
    double? accelerometerY,
    double? accelerometerZ,
    double? gyroscopeX,
    double? gyroscopeY,
    double? gyroscopeZ,
  }) {
    return SensorData(
      timestamp: timestamp ?? this.timestamp,
      accelerometerX: accelerometerX ?? this.accelerometerX,
      accelerometerY: accelerometerY ?? this.accelerometerY,
      accelerometerZ: accelerometerZ ?? this.accelerometerZ,
      gyroscopeX: gyroscopeX ?? this.gyroscopeX,
      gyroscopeY: gyroscopeY ?? this.gyroscopeY,
      gyroscopeZ: gyroscopeZ ?? this.gyroscopeZ,
    );
  }
}

class GaitAnalysisResult {
  final double stepLength;
  final double stepFrequency;
  final double stepWidth;
  final double symmetry;
  final double armSwing;
  final double gaitCycle;
  final List<String> abnormalities;
  final int riskScore;
  final int timestamp;
  final List<String> suggestions;

  GaitAnalysisResult({
    required this.stepLength,
    required this.stepFrequency,
    required this.stepWidth,
    required this.symmetry,
    required this.armSwing,
    required this.gaitCycle,
    required this.abnormalities,
    required this.riskScore,
    required this.timestamp,
    this.suggestions = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'stepLength': stepLength,
      'stepFrequency': stepFrequency,
      'stepWidth': stepWidth,
      'symmetry': symmetry,
      'armSwing': armSwing,
      'gaitCycle': gaitCycle,
      'abnormalities': abnormalities,
      'riskScore': riskScore,
      'timestamp': timestamp,
      'suggestions': suggestions,
    };
  }

  factory GaitAnalysisResult.fromJson(Map<String, dynamic> json) {
    return GaitAnalysisResult(
      stepLength: json['stepLength'] ?? 0,
      stepFrequency: json['stepFrequency'] ?? 0,
      stepWidth: json['stepWidth'] ?? 0,
      symmetry: json['symmetry'] ?? 0,
      armSwing: json['armSwing'] ?? 0,
      gaitCycle: json['gaitCycle'] ?? 0,
      abnormalities: List<String>.from(json['abnormalities'] ?? []),
      riskScore: json['riskScore'] ?? 0,
      timestamp: json['timestamp'] ?? 0,
      suggestions: List<String>.from(json['suggestions'] ?? []),
    );
  }
}
