import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class GaitRecord {
  final double riskProbability;
  final bool isAbnormal;
  final DateTime timestamp;

  GaitRecord({
    required this.riskProbability,
    required this.isAbnormal,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'riskProbability': riskProbability,
      'isAbnormal': isAbnormal,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory GaitRecord.fromJson(Map<String, dynamic> json) {
    return GaitRecord(
      riskProbability: json['riskProbability'] as double,
      isAbnormal: json['isAbnormal'] as bool,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

class DataStorage {
  Directory? _appDirectory;
  File? _gaitRecordsFile;
  File? _warningCountFile;

  // 确保初始化
  Future<void> _ensureInitialized() async {
    if (_appDirectory == null) {
      await initialize();
    }
  }

  Future<void> initialize() async {
    _appDirectory = await getApplicationDocumentsDirectory();
    _gaitRecordsFile = File('${_appDirectory!.path}/gait_records.json');
    _warningCountFile = File('${_appDirectory!.path}/warning_count.json');

    if (!await _gaitRecordsFile!.exists()) {
      await _gaitRecordsFile!.create(recursive: true);
      await _gaitRecordsFile!.writeAsString(jsonEncode([]));
    }

    if (!await _warningCountFile!.exists()) {
      await _warningCountFile!.create(recursive: true);
      await _warningCountFile!.writeAsString(
        jsonEncode({'count': 0, 'lastReset': DateTime.now().toIso8601String()}),
      );
    }
  }

  Future<void> saveGaitRecord(GaitRecord record) async {
    await _ensureInitialized();
    final records = await getGaitRecords();
    records.add(record);
    await _gaitRecordsFile!.writeAsString(
      jsonEncode(records.map((r) => r.toJson()).toList()),
    );
  }

  Future<List<GaitRecord>> getGaitRecords() async {
    await _ensureInitialized();
    final content = await _gaitRecordsFile!.readAsString();
    final List<dynamic> data = jsonDecode(content);
    return data.map((item) => GaitRecord.fromJson(item)).toList();
  }

  Future<List<GaitRecord>> getTodayGaitRecords() async {
    await _ensureInitialized();
    final records = await getGaitRecords();
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    return records.where((record) {
      final timestamp = record.timestamp;
      return timestamp.isAfter(todayStart) && timestamp.isBefore(todayEnd);
    }).toList();
  }

  Future<int> getWarningCountToday() async {
    await _ensureInitialized();
    final content = await _warningCountFile!.readAsString();
    final data = jsonDecode(content);
    final lastReset = DateTime.parse(data['lastReset'] as String);
    final today = DateTime.now();

    if (lastReset.year != today.year ||
        lastReset.month != today.month ||
        lastReset.day != today.day) {
      await _warningCountFile!.writeAsString(
        jsonEncode({'count': 0, 'lastReset': DateTime.now().toIso8601String()}),
      );
      return 0;
    }

    return data['count'] as int;
  }

  Future<void> incrementWarningCount() async {
    await _ensureInitialized();
    final content = await _warningCountFile!.readAsString();
    final data = jsonDecode(content);
    final count = (data['count'] as int) + 1;

    await _warningCountFile!.writeAsString(
      jsonEncode({'count': count, 'lastReset': data['lastReset']}),
    );
  }
}
