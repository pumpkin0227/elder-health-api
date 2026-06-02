import 'package:flutter/material.dart';
import 'package:elder_app/models/gait_model.dart';

class GaitSummaryPage extends StatelessWidget {
  final GaitAnalysisResult report;

  const GaitSummaryPage({Key? key, required this.report}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(report.timestamp);
    final formattedDate = '${date.year}年${date.month}月${date.day}日 ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('步态分析总结报告'),
        centerTitle: true,
        backgroundColor: const Color(0xFF4A90E2),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 报告标题和日期
              _buildHeader(formattedDate),
              const SizedBox(height: 24),

              // 整体评估
              _buildOverallAssessment(),
              const SizedBox(height: 24),

              // 关键指标
              _buildKeyMetrics(),
              const SizedBox(height: 24),

              // 异常检测结果
              if (report.abnormalities.isNotEmpty) _buildAbnormalities(),
              const SizedBox(height: 24),

              // 健康风险评估
              _buildHealthRiskAssessment(),
              const SizedBox(height: 24),

              // 个性化改善建议
              _buildPersonalizedAdvice(),
              const SizedBox(height: 24),

              // 后续行动指南
              _buildActionGuide(),
              const SizedBox(height: 24),

              // 保存报告提示
              _buildSaveTip(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String date) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFF4A90E2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_walk,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '步态分析总结报告',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '分析日期: $date',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallAssessment() {
    final isNormal = report.riskScore < 30;
    final isMild = report.riskScore < 60 && report.riskScore >= 30;

    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.assessment,
                color: isNormal ? Colors.green : isMild ? Colors.orange : Colors.red,
                size: 24,
              ),
              const SizedBox(width: 8),
              const Text(
                '整体评估',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isNormal
                  ? Colors.green.withOpacity(0.1)
                  : isMild
                      ? Colors.orange.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isNormal ? Icons.check_circle : isMild ? Icons.warning : Icons.error,
                  color: isNormal ? Colors.green : isMild ? Colors.orange : Colors.red,
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isNormal
                            ? '步态良好'
                            : isMild
                                ? '需要关注'
                                : '需要重视',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isNormal
                              ? Colors.green
                              : isMild
                                  ? Colors.orange
                                  : Colors.red,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isNormal
                            ? '您的步态正常，继续保持良好的运动习惯！'
                            : isMild
                                ? '存在轻度步态异常，建议进行针对性锻炼。'
                                : '步态异常较明显，建议咨询医生或康复师。',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF666666),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyMetrics() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.insights,
                color: Color(0xFF4A90E2),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                '关键指标',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _buildMetricCard('步幅', '${report.stepLength.toStringAsFixed(1)} cm', Icons.straighten, '正常范围约 60-80cm'),
              _buildMetricCard('步频', '${report.stepFrequency.toStringAsFixed(0)} 步/分钟', Icons.speed, '正常范围约 90-120 步/分钟'),
              _buildMetricCard('对称性', '${report.symmetry.toStringAsFixed(0)}%', Icons.balance, '对称性越高越好'),
              _buildMetricCard('风险评分', '${report.riskScore} 分', Icons.priority_high, '分数越低越好'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, String description) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF4A90E2)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF666666),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF999999),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAbnormalities() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFF5A623),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                '异常发现',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...report.abnormalities.map((abnormality) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.radio_button_unchecked,
                    size: 16,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      abnormality,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHealthRiskAssessment() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.health_and_safety,
                color: Color(0xFF9013FE),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                '健康风险评估',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '风险等级',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: report.riskScore < 30
                            ? Colors.green.withOpacity(0.2)
                            : report.riskScore < 60
                                ? Colors.orange.withOpacity(0.2)
                                : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        report.riskScore < 30
                            ? '低风险'
                            : report.riskScore < 60
                                ? '中风险'
                                : '高风险',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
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
                const SizedBox(height: 12),
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: report.riskScore / 100,
                    child: Container(
                      decoration: BoxDecoration(
                        color: report.riskScore < 30
                            ? Colors.green
                            : report.riskScore < 60
                                ? Colors.orange
                                : Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _getRiskDescription(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getRiskDescription() {
    if (report.riskScore < 30) {
      return '当前步态状态良好，跌倒风险较低。建议继续保持规律的运动习惯，维持良好的身体状态。';
    } else if (report.riskScore < 60) {
      return '步态存在轻度异常，跌倒风险中等。建议进行针对性的康复训练，加强平衡能力和下肢力量。';
    } else {
      return '步态异常较为明显，跌倒风险较高。建议及时咨询医生或康复治疗师，制定专业的康复方案。';
    }
  }

  Widget _buildPersonalizedAdvice() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.lightbulb,
                color: Color(0xFFF5A623),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                '个性化改善建议',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._getPersonalizedAdvices().map((advice) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4A90E2),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      advice,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF333333),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  List<String> _getPersonalizedAdvices() {
    if (report.riskScore < 30) {
      return [
        '保持每天 30 分钟的步行习惯，选择平坦安全的路线',
        '每周进行 2-3 次简单的平衡训练，如单脚站立',
        '注意补充钙质和维生素 D，维持骨骼健康',
        '穿着舒适防滑的鞋子，避免穿拖鞋或高跟鞋走路',
      ];
    } else if (report.riskScore < 60) {
      return [
        '每天进行 15-20 分钟的平衡训练，如太极或瑜伽',
        '增加下肢力量训练，如坐姿抬腿、靠墙静蹲等',
        '建议使用辅助器具（如拐杖）提高行走安全性',
        '定期复查步态变化，观察改善效果',
        '在家中安装扶手，特别是卫生间和走廊',
      ];
    } else {
      return [
        '尽快咨询康复治疗师，制定专业康复计划',
        '避免独自外出或走夜路，尽量有人陪伴',
        '考虑使用助行器，确保行走安全',
        '家中进行适老化改造，移除障碍物',
        '每天进行简单的康复练习，但避免过度劳累',
        '定期与医生沟通，及时调整康复方案',
      ];
    }
  }

  Widget _buildActionGuide() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.checklist,
                color: Color(0xFF9013FE),
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                '后续行动指南',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildActionItem('立即行动', _getImmediateActions(), Colors.red.withOpacity(0.1)),
          const SizedBox(height: 12),
          _buildActionItem('短期计划（1-2周）', _getShortTermActions(), Colors.orange.withOpacity(0.1)),
          const SizedBox(height: 12),
          _buildActionItem('长期目标（1-3月）', _getLongTermActions(), Colors.green.withOpacity(0.1)),
        ],
      ),
    );
  }

  Widget _buildActionItem(String title, List<String> actions, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 12),
          ...actions.map((action) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: Color(0xFF4A90E2),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      action,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF333333),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  List<String> _getImmediateActions() {
    if (report.riskScore < 30) {
      return [
        '整理家中环境，确保行走路线通畅',
        '检查家中照明，确保光线充足',
      ];
    } else if (report.riskScore < 60) {
      return [
        '检查家中安全隐患，移除障碍物',
        '准备防滑鞋，避免穿拖鞋',
        '告诉家人您的步态情况，寻求支持',
      ];
    } else {
      return [
        '安排家人或陪护陪同外出',
        '检查家中所有区域的安全性',
        '准备必要的辅助器具',
        '尽快预约医生或康复师咨询',
      ];
    }
  }

  List<String> _getShortTermActions() {
    if (report.riskScore < 30) {
      return [
        '开始规律的步行计划',
        '尝试简单的平衡训练',
      ];
    } else if (report.riskScore < 60) {
      return [
        '开始每日平衡和力量练习',
        '观察步态变化，记录进步',
        '考虑参加社区康复课程',
      ];
    } else {
      return [
        '按照康复师指导开始练习',
        '每周记录步态变化情况',
        '安排第一次复查',
      ];
    }
  }

  List<String> _getLongTermActions() {
    if (report.riskScore < 30) {
      return [
        '维持良好的运动习惯',
        '每 3 个月进行一次步态评估',
        '保持积极健康的生活方式',
      ];
    } else if (report.riskScore < 60) {
      return [
        '坚持康复训练 3 个月',
        '进行第二次步态评估',
        '逐步增加活动强度和范围',
      ];
    } else {
      return [
        '完成专业康复疗程',
        '定期评估康复效果',
        '建立长期的健康管理计划',
      ];
    }
  }

  Widget _buildSaveTip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F0FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: const [
          Icon(
            Icons.save_alt,
            color: Color(0xFF4A90E2),
            size: 24,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '报告已保存',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A90E2),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '本报告已自动保存至健康管理中心，您可以随时查阅历史记录。',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
