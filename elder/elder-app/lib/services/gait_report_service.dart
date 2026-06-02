import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:elder_app/models/gait_model.dart';

class GaitReportService {
  static const String _reportsKey = 'gait_reports';
  static const String _baseUrl = 'http://localhost:8081/api/elder/gait';

  // 保存步态分析报告
  Future<void> saveReport(GaitAnalysisResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final reports = await getReports();
    reports.add(result);
    await prefs.setString(
        _reportsKey, jsonEncode(reports.map((r) => r.toJson()).toList()));
  }

  // 获取所有步态分析报告（先从API获取，失败则从本地获取）
  Future<List<GaitAnalysisResult>> getReports() async {
    List<GaitAnalysisResult> apiReports = [];

    try {
      // 尝试从后端API获取报告
      final response = await http.get(
        Uri.parse('$_baseUrl/reports/elder001'),
      );

      if (response.statusCode == 200) {
        final reportsList = jsonDecode(response.body) as List;
        apiReports =
            reportsList.map((r) => GaitAnalysisResult.fromJson(r)).toList();
      }
    } catch (e) {
      print('从API获取报告失败: $e');
    }

    // 从本地存储获取
    final prefs = await SharedPreferences.getInstance();
    final reportsJson = prefs.getString(_reportsKey);
    List<GaitAnalysisResult> localReports = [];
    if (reportsJson != null) {
      final reportsList = jsonDecode(reportsJson) as List;
      localReports =
          reportsList.map((r) => GaitAnalysisResult.fromJson(r)).toList();
    }

    // 合并报告并去重（基于timestamp）
    final allReports = <int, GaitAnalysisResult>{};

    // 添加本地报告
    for (final report in localReports) {
      if (!allReports.containsKey(report.timestamp)) {
        allReports[report.timestamp] = report;
      }
    }

    // 添加API报告（API报告优先级更高，会覆盖同timestamp的本地报告）
    for (final report in apiReports) {
      allReports[report.timestamp] = report;
    }

    // 按时间戳降序排序
    final mergedReports = allReports.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    // 同步到本地存储
    await prefs.setString(
        _reportsKey, jsonEncode(mergedReports.map((r) => r.toJson()).toList()));

    return mergedReports;
  }

  // 获取最近的报告
  Future<GaitAnalysisResult?> getLatestReport() async {
    final reports = await getReports();
    if (reports.isEmpty) {
      return null;
    }
    reports.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return reports.first;
  }

  // 获取报告历史趋势
  Future<Map<String, List<double>>> getTrends() async {
    final reports = await getReports();
    if (reports.isEmpty) {
      return {};
    }

    // 按时间排序
    reports.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final trends = {
      'stepLength': <double>[],
      'stepFrequency': <double>[],
      'stepWidth': <double>[],
      'symmetry': <double>[],
      'armSwing': <double>[],
      'gaitCycle': <double>[],
      'riskScore': <double>[],
    };

    for (final report in reports) {
      trends['stepLength']!.add(report.stepLength);
      trends['stepFrequency']!.add(report.stepFrequency);
      trends['stepWidth']!.add(report.stepWidth);
      trends['symmetry']!.add(report.symmetry);
      trends['armSwing']!.add(report.armSwing);
      trends['gaitCycle']!.add(report.gaitCycle);
      trends['riskScore']!.add(report.riskScore.toDouble());
    }

    return trends;
  }

  // 生成分析报告
  String generateReport(GaitAnalysisResult result) {
    final riskLevel = _getRiskLevel(result.riskScore);
    final advice = _getProfessionalAdvice(result);

    return '''
步态分析报告
================

分析时间: ${_formatTimestamp(result.timestamp)}

关键参数:
- 步幅: ${result.stepLength.toStringAsFixed(1)} cm
- 步频: ${result.stepFrequency.toStringAsFixed(0)} 步/分钟
- 步宽: ${result.stepWidth.toStringAsFixed(1)} cm
- 步态周期: ${result.gaitCycle.toStringAsFixed(2)} 秒
- 对称性: ${result.symmetry.toStringAsFixed(0)}%
- 摆臂幅度: ${result.armSwing.toStringAsFixed(0)} 度
- 风险评分: ${result.riskScore} 分
- 状态: $riskLevel

异常指标:
${result.abnormalities.isEmpty ? '- 无' : result.abnormalities.map((a) => '- $a').join('\n')}

专业建议:
$advice
''';
  }

  // 格式化时间戳
  String _formatTimestamp(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }

  // 获取风险等级
  String _getRiskLevel(int riskScore) {
    if (riskScore < 30) return '正常';
    if (riskScore < 60) return '轻度异常';
    return '中度异常';
  }

  // 获取专业建议
  String _getProfessionalAdvice(GaitAnalysisResult result) {
    if (result.riskScore < 30) {
      return '步态分析结果正常，建议保持规律的行走锻炼，维持良好的身体状态。';
    } else if (result.riskScore < 60) {
      return '存在轻度步态异常，建议进行针对性的康复训练，如平衡训练和下肢力量训练，定期复查。';
    } else {
      return '存在中度步态异常，建议咨询专业医生或康复治疗师，制定个性化的康复方案，加强日常监测。';
    }
  }

  // 清空所有报告
  Future<void> clearReports() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_reportsKey);
  }

  // 删除指定报告
  Future<void> deleteReport(int timestamp) async {
    final reports = await getReports();
    final updatedReports =
        reports.where((r) => r.timestamp != timestamp).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_reportsKey,
        jsonEncode(updatedReports.map((r) => r.toJson()).toList()));
  }
}
