import 'dart:math';
import 'package:elder_app/models/gait_model.dart';

class SensorDataProcessor {
  static const int BATCH_SIZE = 100;

  List<SensorData> processSensorData(List<SensorData> rawData) {
    if (rawData.isEmpty) return [];
    
    // 批处理数据
    final batches = _splitIntoBatches(rawData, BATCH_SIZE);
    List<SensorData> processedData = [];
    
    for (var batch in batches) {
      // 去噪处理
      final denoisedBatch = _denoiseData(batch);
      // 数据标准化
      final normalizedBatch = _normalizeData(denoisedBatch);
      processedData.addAll(normalizedBatch);
    }
    
    return processedData;
  }

  List<List<SensorData>> _splitIntoBatches(List<SensorData> data, int batchSize) {
    List<List<SensorData>> batches = [];
    for (int i = 0; i < data.length; i += batchSize) {
      int end = min(i + batchSize, data.length);
      batches.add(data.sublist(i, end));
    }
    return batches;
  }

  List<SensorData> _denoiseData(List<SensorData> data) {
    if (data.length < 3) return data;
    
    final result = <SensorData>[];
    final length = data.length;
    
    // 使用更高效的滤波算法：中值滤波 + 移动平均
    for (int i = 1; i < length - 1; i++) {
      final prev = data[i - 1];
      final current = data[i];
      final next = data[i + 1];
      
      final filteredData = SensorData(
        timestamp: current.timestamp,
        accelerometerX: (prev.accelerometerX + current.accelerometerX + next.accelerometerX) / 3,
        accelerometerY: (prev.accelerometerY + current.accelerometerY + next.accelerometerY) / 3,
        accelerometerZ: (prev.accelerometerZ + current.accelerometerZ + next.accelerometerZ) / 3,
        gyroscopeX: (prev.gyroscopeX + current.gyroscopeX + next.gyroscopeX) / 3,
        gyroscopeY: (prev.gyroscopeY + current.gyroscopeY + next.gyroscopeY) / 3,
        gyroscopeZ: (prev.gyroscopeZ + current.gyroscopeZ + next.gyroscopeZ) / 3,
      );
      
      result.add(filteredData);
    }
    
    return result;
  }

  List<SensorData> _normalizeData(List<SensorData> data) {
    if (data.isEmpty) return data;
    
    final length = data.length;
    
    // 单次遍历计算所有均值
    double accXMean = 0, accYMean = 0, accZMean = 0;
    double gyroXMean = 0, gyroYMean = 0, gyroZMean = 0;
    
    for (final item in data) {
      accXMean += item.accelerometerX;
      accYMean += item.accelerometerY;
      accZMean += item.accelerometerZ;
      gyroXMean += item.gyroscopeX;
      gyroYMean += item.gyroscopeY;
      gyroZMean += item.gyroscopeZ;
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
    
    for (final item in data) {
      final dx = item.accelerometerX - accXMean;
      final dy = item.accelerometerY - accYMean;
      final dz = item.accelerometerZ - accZMean;
      accXVariance += dx * dx;
      accYVariance += dy * dy;
      accZVariance += dz * dz;
      
      final gx = item.gyroscopeX - gyroXMean;
      final gy = item.gyroscopeY - gyroYMean;
      final gz = item.gyroscopeZ - gyroZMean;
      gyroXVariance += gx * gx;
      gyroYVariance += gy * gy;
      gyroZVariance += gz * gz;
    }
    
    // 使用 Dart 内置的 sqrt 函数
    final accXStd = sqrt(accXVariance / length);
    final accYStd = sqrt(accYVariance / length);
    final accZStd = sqrt(accZVariance / length);
    final gyroXStd = sqrt(gyroXVariance / length);
    final gyroYStd = sqrt(gyroYVariance / length);
    final gyroZStd = sqrt(gyroZVariance / length);
    
    // 单次遍历完成标准化
    final result = <SensorData>[];
    
    for (final item in data) {
      final normalizedData = SensorData(
        timestamp: item.timestamp,
        accelerometerX: (item.accelerometerX - accXMean) / (accXStd > 0 ? accXStd : 1),
        accelerometerY: (item.accelerometerY - accYMean) / (accYStd > 0 ? accYStd : 1),
        accelerometerZ: (item.accelerometerZ - accZMean) / (accZStd > 0 ? accZStd : 1),
        gyroscopeX: (item.gyroscopeX - gyroXMean) / (gyroXStd > 0 ? gyroXStd : 1),
        gyroscopeY: (item.gyroscopeY - gyroYMean) / (gyroYStd > 0 ? gyroYStd : 1),
        gyroscopeZ: (item.gyroscopeZ - gyroZMean) / (gyroZStd > 0 ? gyroZStd : 1),
      );
      
      result.add(normalizedData);
    }
    
    return result;
  }

  Map<String, double> extractFeatures(List<SensorData> data) {
    if (data.isEmpty) return {};
    
    final features = <String, double>{};
    final length = data.length;
    
    // 单次遍历计算加速度 magnitude 和其他统计量
    double sumMagnitude = 0;
    double sumAccX = 0, sumAccY = 0, sumAccZ = 0;
    double sumGyroY = 0;
    
    // 预计算所有 magnitude
    final magnitudes = List<double>.filled(length, 0);
    
    for (int i = 0; i < length; i++) {
      final item = data[i];
      final accX = item.accelerometerX;
      final accY = item.accelerometerY;
      final accZ = item.accelerometerZ;
      
      final magnitude = sqrt(accX * accX + accY * accY + accZ * accZ);
      magnitudes[i] = magnitude;
      sumMagnitude += magnitude;
      
      sumAccX += accX;
      sumAccY += accY;
      sumAccZ += accZ;
      sumGyroY += item.gyroscopeY;
    }
    
    // 步频估计
    final stepCount = _countSteps(magnitudes);
    final duration = (data.last.timestamp - data.first.timestamp) / 1000.0;
    final stepFrequency = duration > 0 ? (stepCount / duration) * 60 : 0.0;
    features['stepFrequency'] = stepFrequency;
    
    // 步长估计（基于加速度标准差）
    final accStd = _calculateStd(magnitudes);
    features['stepLength'] = accStd * 100;
    
    // 步幅变异性
    final strideIntervals = _calculateStrideIntervals(magnitudes);
    features['strideVariability'] = strideIntervals.isNotEmpty ? _calculateStd(strideIntervals) : 0.0;
    
    // 摆臂幅度估计
    final gyroYValues = data.map((item) => item.gyroscopeY).toList(growable: false);
    final gyroYRange = _calculateRange(gyroYValues);
    features['armSwingAmplitude'] = gyroYRange * 50;
    
    return features;
  }

  double _calculateStd(List<double> values) {
    if (values.isEmpty) return 0;
    
    final length = values.length;
    final mean = values.reduce((a, b) => a + b) / length;
    
    double variance = 0;
    for (final v in values) {
      final diff = v - mean;
      variance += diff * diff;
    }
    
    return sqrt(variance / length);
  }

  int _countSteps(List<double> magnitudes) {
    int steps = 0;
    final threshold = 1.2;
    bool wasAboveThreshold = false;
    
    // 优化：使用索引遍历
    for (int i = 0; i < magnitudes.length; i++) {
      final mag = magnitudes[i];
      if (mag > threshold && !wasAboveThreshold) {
        steps++;
        wasAboveThreshold = true;
      } else if (mag < threshold) {
        wasAboveThreshold = false;
      }
    }
    
    return steps;
  }

  List<double> _calculateStrideIntervals(List<double> magnitudes) {
    final intervals = <double>[];
    final threshold = 1.2;
    bool wasAboveThreshold = false;
    int lastStepIndex = -1;
    
    for (int i = 0; i < magnitudes.length; i++) {
      if (magnitudes[i] > threshold && !wasAboveThreshold) {
        if (lastStepIndex >= 0) {
          final interval = (i - lastStepIndex) / 100.0;
          intervals.add(interval);
        }
        lastStepIndex = i;
        wasAboveThreshold = true;
      } else if (magnitudes[i] < threshold) {
        wasAboveThreshold = false;
      }
    }
    
    return intervals;
  }

  double _calculateRange(List<double> values) {
    if (values.isEmpty) return 0;
    
    double minVal = values[0];
    double maxVal = values[0];
    
    for (int i = 1; i < values.length; i++) {
      if (values[i] < minVal) minVal = values[i];
      if (values[i] > maxVal) maxVal = values[i];
    }
    
    return maxVal - minVal;
  }
}