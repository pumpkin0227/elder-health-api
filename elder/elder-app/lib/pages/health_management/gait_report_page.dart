import 'package:flutter/material.dart';
import 'package:elder_app/services/gait_report_service.dart';
import 'package:elder_app/models/gait_model.dart';
import 'package:elder_app/pages/health_management/gait_summary_page.dart';

class GaitReportPage extends StatefulWidget {
  const GaitReportPage({Key? key}) : super(key: key);

  @override
  _GaitReportPageState createState() => _GaitReportPageState();
}

class _GaitReportPageState extends State<GaitReportPage> {
  final GaitReportService _reportService = GaitReportService();
  List<GaitAnalysisResult> _reports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final reports = await _reportService.getReports();
      if (mounted) {
        setState(() {
          _reports = reports;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('加载报告失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('步态分析报告'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              const Text(
                '历史分析记录',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '查看您的步态分析历史',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF666666),
                ),
              ),
              const SizedBox(height: 32),
              if (_isLoading)
                const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFFF5A623),
                  ),
                )
              else if (_reports.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        spreadRadius: 2,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history,
                        size: 64,
                        color: Colors.grey.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '暂无分析记录',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '请先进行步态分析',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF666666),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _reports.length,
                  itemBuilder: (context, index) {
                    final report = _reports[index];
                    return _buildReportCard(report);
                  },
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard(GaitAnalysisResult report) {
    final date = DateTime.fromMillisecondsSinceEpoch(report.timestamp);
    final formattedDate =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedDate,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF999999),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: report.riskScore < 30
                        ? Colors.green.withOpacity(0.1)
                        : report.riskScore < 60
                            ? Colors.orange.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    report.riskScore < 30
                        ? '正常'
                        : report.riskScore < 60
                            ? '轻度异常'
                            : '中度异常',
                    style: TextStyle(
                      fontSize: 12,
                      color: report.riskScore < 30
                          ? Colors.green
                          : report.riskScore < 60
                              ? Colors.orange
                              : Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricItem(
                    '步幅', '${report.stepLength.toStringAsFixed(1)} cm'),
                _buildMetricItem(
                    '步频', '${report.stepFrequency.toStringAsFixed(0)} 步/分钟'),
                _buildMetricItem(
                    '步宽', '${report.stepWidth.toStringAsFixed(1)} cm'),
                _buildMetricItem(
                    '步态周期', '${report.gaitCycle.toStringAsFixed(2)} 秒'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricItem(
                    '对称性', '${report.symmetry.toStringAsFixed(0)}%'),
                _buildMetricItem(
                    '摆臂幅度', '${report.armSwing.toStringAsFixed(0)} 度'),
                _buildMetricItem('风险评分', '${report.riskScore} 分'),
                _buildMetricItem('状态', _getRiskLevel(report.riskScore)),
              ],
            ),
            if (report.abnormalities.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    '异常指标:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...report.abnormalities.map((abnormality) {
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '- $abnormality',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '专业建议:',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...(report.suggestions.isNotEmpty
                      ? report.suggestions.map((suggestion) => Text(
                            '- $suggestion',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ))
                      : [
                          Text(
                            _getProfessionalAdvice(report),
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          )
                        ]),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GaitSummaryPage(report: report),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A90E2),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.description, size: 18),
                  SizedBox(width: 8),
                  Text(
                    '查看完整总结报告',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String title, String value) {
    return Expanded(
      child: Column(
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
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }

  String _getRiskLevel(int riskScore) {
    if (riskScore < 30) return '正常';
    if (riskScore < 60) return '轻度异常';
    return '中度异常';
  }

  String _getProfessionalAdvice(GaitAnalysisResult result) {
    if (result.riskScore < 30) {
      return '步态分析结果正常，建议保持规律的行走锻炼，维持良好的身体状态。';
    } else if (result.riskScore < 60) {
      return '存在轻度步态异常，建议进行针对性的康复训练，如平衡训练和下肢力量训练，定期复查。';
    } else {
      return '存在中度步态异常，建议咨询专业医生或康复治疗师，制定个性化的康复方案，加强日常监测。';
    }
  }
}
