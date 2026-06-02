import 'package:flutter/material.dart';

class RiskAlertCard extends StatelessWidget {
  final List<String> riskFlags;
  final String summary;
  final String recommendedAction;
  final String? elderName;
  final DateTime? alertTime;
  final VoidCallback? onCallElder;
  final VoidCallback? onSuggestHospital;
  final VoidCallback? onViewDetails;
  final bool isExpanded;

  const RiskAlertCard({
    Key? key,
    required this.riskFlags,
    required this.summary,
    required this.recommendedAction,
    this.elderName,
    this.alertTime,
    this.onCallElder,
    this.onSuggestHospital,
    this.onViewDetails,
    this.isExpanded = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: _getHighestSeverityColor(),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getHighestSeverityColor().withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _getHighestSeverityIcon(),
                  color: _getHighestSeverityColor(),
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        elderName != null
                            ? '$elderName - 健康预警'
                            : '健康预警',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (alertTime != null)
                        Text(
                          _formatTime(alertTime!),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getHighestSeverityColor(),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getHighestSeverityText(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (riskFlags.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: riskFlags.map((flag) {
                      return Chip(
                        label: Text(
                          _getRiskLabel(flag),
                          style: TextStyle(
                            color: _getRiskColor(flag),
                            fontSize: 12,
                          ),
                        ),
                        backgroundColor: _getRiskColor(flag).withOpacity(0.1),
                        side: BorderSide(
                          color: _getRiskColor(flag),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  '风险描述',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  summary,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.orange,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lightbulb,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          recommendedAction,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onCallElder,
                        icon: const Icon(Icons.phone),
                        label: const Text('联系老人'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onSuggestHospital,
                        icon: const Icon(Icons.local_hospital),
                        label: const Text('建议就医'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                if (onViewDetails != null) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: onViewDetails,
                      child: const Text('查看详细问答记录 >'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getHighestSeverityColor() {
    if (riskFlags.contains('emergency')) {
      return Colors.red;
    } else if (riskFlags.contains('fall_risk') ||
               riskFlags.contains('cognitive_risk') ||
               riskFlags.contains('medication_risk')) {
      return Colors.orange;
    }
    return Colors.yellow[800]!;
  }

  IconData _getHighestSeverityIcon() {
    if (riskFlags.contains('emergency')) {
      return Icons.warning;
    } else if (riskFlags.contains('fall_risk')) {
      return Icons.accessibility_new;
    } else if (riskFlags.contains('cognitive_risk')) {
      return Icons.psychology;
    } else if (riskFlags.contains('medication_risk')) {
      return Icons.medication;
    }
    return Icons.info;
  }

  String _getHighestSeverityText() {
    if (riskFlags.contains('emergency')) {
      return '紧急';
    } else if (riskFlags.contains('fall_risk')) {
      return '跌倒风险';
    } else if (riskFlags.contains('cognitive_risk')) {
      return '认知风险';
    } else if (riskFlags.contains('medication_risk')) {
      return '用药风险';
    }
    return '注意';
  }

  Color _getRiskColor(String risk) {
    switch (risk) {
      case 'emergency':
        return Colors.red;
      case 'fall_risk':
        return Colors.orange;
      case 'cognitive_risk':
        return Colors.purple;
      case 'medication_risk':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String _getRiskLabel(String risk) {
    switch (risk) {
      case 'fall_risk':
        return '跌倒风险';
      case 'cognitive_risk':
        return '认知风险';
      case 'medication_risk':
        return '用药风险';
      case 'emergency':
        return '紧急';
      default:
        return risk;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}分钟前';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}小时前';
    } else {
      return '${diff.inDays}天前';
    }
  }
}

class RiskAlertList extends StatelessWidget {
  final List<Map<String, dynamic>> alerts;
  final Function(Map<String, dynamic>)? onTap;

  const RiskAlertList({
    Key? key,
    required this.alerts,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle,
              size: 64,
              color: Colors.green[400],
            ),
            const SizedBox(height: 16),
            const Text(
              '暂无风险预警',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: alerts.length,
      itemBuilder: (context, index) {
        final alert = alerts[index];
        return RiskAlertCard(
          riskFlags: List<String>.from(alert['riskFlags'] ?? []),
          summary: alert['summary'] ?? '',
          recommendedAction: alert['recommendedAction'] ?? '',
          elderName: alert['elderName'],
          alertTime: alert['alertTime'],
          onCallElder: () => onTap?.call(alert),
          onSuggestHospital: () => onTap?.call(alert),
          onViewDetails: () => onTap?.call(alert),
        );
      },
    );
  }
}
