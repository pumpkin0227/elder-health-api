import 'data_storage.dart';

class DailyReport {
  final String userName;
  final int totalGaitTests;
  final int normalGaitCount;
  final int abnormalGaitCount;
  final double normalRate;
  final DateTime generatedAt;

  DailyReport({
    required this.userName,
    required this.totalGaitTests,
    required this.normalGaitCount,
    required this.abnormalGaitCount,
    required this.normalRate,
    required this.generatedAt,
  });

  String toSpeechText() {
    final buffer = StringBuffer();

    if (totalGaitTests == 0) {
      return '您好，$userName。暂无今日健康数据，请先进行一些健康检测。';
    }

    buffer.write('您好，$userName。您今天健康状况总体良好。');

    if (totalGaitTests > 0) {
      buffer.write('您一共检测了$totalGaitTests次步态，');
      buffer.write('正常率为${normalRate.toStringAsFixed(0)}%。');
      if (abnormalGaitCount > 0) {
        buffer.write('其中有$abnormalGaitCount次检测到步态异常，请注意休息。');
      }
    }

    return buffer.toString();
  }

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'totalGaitTests': totalGaitTests,
        'normalGaitCount': normalGaitCount,
        'abnormalGaitCount': abnormalGaitCount,
        'normalRate': normalRate,
        'generatedAt': generatedAt.toIso8601String(),
      };
}

class DailyReportGenerator {
  final DataStorage _dataStorage;
  String _userName = '爷爷奶奶';

  DailyReportGenerator({DataStorage? dataStorage})
      : _dataStorage = dataStorage ?? DataStorage();

  void setUserName(String name) {
    _userName = name;
  }

  Future<DailyReport> generateTodayReport() async {
    final gaitRecords = await _dataStorage.getTodayGaitRecords();

    int totalGaitTests = gaitRecords.length;
    int normalGaitCount = gaitRecords.where((r) => !r.isAbnormal).length;
    int abnormalGaitCount = gaitRecords.where((r) => r.isAbnormal).length;
    double normalRate =
        totalGaitTests > 0 ? (normalGaitCount / totalGaitTests) * 100 : 0.0;

    return DailyReport(
      userName: _userName,
      totalGaitTests: totalGaitTests,
      normalGaitCount: normalGaitCount,
      abnormalGaitCount: abnormalGaitCount,
      normalRate: normalRate,
      generatedAt: DateTime.now(),
    );
  }

  bool hasData() {
    return false;
  }
}
