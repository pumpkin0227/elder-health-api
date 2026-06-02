import 'dart:async';
import 'package:flutter/material.dart';
import 'daily_report.dart';
import 'data_storage.dart';

class HealthCareAssistant {
  final DailyReportGenerator _reportGenerator;
  final DataStorage _dataStorage;
  String _userName = '爷爷奶奶';
  bool _isLoadingAnswer = false;

  HealthCareAssistant({
    DailyReportGenerator? reportGenerator,
    DataStorage? dataStorage,
  })  : _reportGenerator = reportGenerator ?? DailyReportGenerator(),
        _dataStorage = dataStorage ?? DataStorage();

  void setUserName(String name) {
    _userName = name;
    _reportGenerator.setUserName(name);
  }

  Future<String> getMorningGreeting() async {
    final now = DateTime.now();
    final hour = now.hour;
    String greeting = '';

    if (hour < 12) {
      greeting = '早上好';
    } else if (hour < 18) {
      greeting = '下午好';
    } else {
      greeting = '晚上好';
    }

    final report = await _reportGenerator.generateTodayReport();
    String reportText = report.toSpeechText();

    return '$greeting，$reportText';
  }

  Widget buildAssistantPanel(BuildContext context) {
    return FutureBuilder<DailyReport>(
      future: _reportGenerator.generateTodayReport(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final report = snapshot.data;
        if (report == null || report.totalGaitTests == 0) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 48,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '暂无今日数据',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '请先进行步态检测',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          );
        }

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.summarize, color: Colors.deepPurple),
                    SizedBox(width: 8),
                    Text(
                      '今日健康摘要',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const Divider(),
                _buildSummaryRow(
                  Icons.directions_walk,
                  '步态检测',
                  '${report.totalGaitTests}次',
                  '正常率${report.normalRate.toStringAsFixed(0)}%',
                  report.normalRate >= 80 ? Colors.green : Colors.orange,
                ),
                SizedBox(height: 20),
                Text(
                  '健康建议',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _getHealthAdvice(report),
                    style: TextStyle(color: Colors.blue, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow(
    IconData icon,
    String title,
    String value,
    String subtitle,
    Color statusColor,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: statusColor, size: 20),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 14, color: Colors.grey)),
              Text(value,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Text(subtitle,
            style: TextStyle(
                fontSize: 12, color: statusColor, fontWeight: FontWeight.w500)),
      ],
    );
  }

  String _getHealthAdvice(DailyReport report) {
    if (report.normalRate >= 80) {
      return '您的步态检测结果良好，继续保持规律的行走习惯，有助于维持身体健康。';
    } else if (report.normalRate >= 50) {
      return '您的步态检测结果有轻微异常，建议适当休息，避免过度劳累，保持良好的行走姿势。';
    } else {
      return '您的步态检测结果存在异常，建议减少活动量，多做腿部放松练习，如有必要请咨询医生。';
    }
  }

  Future<void> _showBottomSheet(BuildContext context, String content) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(20),
                    children: [
                      Row(
                        children: [
                          Icon(Icons.health_and_safety,
                              color: Colors.deepPurple, size: 40),
                          SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '健康AI管家',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '全天守护您的健康',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            content,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
