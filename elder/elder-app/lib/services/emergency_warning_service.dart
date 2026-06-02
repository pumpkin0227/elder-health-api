import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:elder_app/services/database_service.dart';

/// 紧急风险预警服务
class EmergencyWarningService {
  static final EmergencyWarningService _instance = EmergencyWarningService._internal();
  factory EmergencyWarningService() => _instance;
  EmergencyWarningService._internal();

  /// 高风险关键词（需要立即就医）
  static const List<String> _criticalKeywords = [
    '胸痛', '胸闷', '心绞痛', '心肌梗死', '心梗', '心脏骤停',
    '呼吸困难', '喘不上气', '窒息', '呼吸衰竭',
    '失去意识', '昏迷', '晕倒', '晕厥', '意识不清',
    '剧烈头痛', '爆炸样头痛',
    '大出血', '大量出血', '吐血', '咳血', '便血',
    '严重腹痛', '急性腹痛',
    '中风', '脑卒中', '脑梗', '脑溢血',
    '中毒', '食物中毒', '药物中毒',
    '严重过敏', '过敏性休克',
    '高处坠落', '严重外伤', '车祸',
    '自杀', '自残',
  ];

  /// 中等风险关键词（建议就医）
  static const List<String> _warningKeywords = [
    '持续发烧', '高热不退', '发烧超过3天',
    '持续呕吐', '频繁呕吐',
    '剧烈疼痛',
    '视物模糊', '突然失明',
    '言语不清', '说话困难',
    '肢体麻木', '偏瘫',
    '心慌', '心悸',
    '严重腹泻',
    '黄疸',
  ];

  /// 检查消息是否包含紧急关键词
  WarningLevel checkMessage(String message) {
    message = message.toLowerCase();
    
    for (final keyword in _criticalKeywords) {
      if (message.contains(keyword.toLowerCase())) {
        return WarningLevel.critical;
      }
    }
    
    for (final keyword in _warningKeywords) {
      if (message.contains(keyword.toLowerCase())) {
        return WarningLevel.warning;
      }
    }
    
    return WarningLevel.normal;
  }

  /// 显示紧急预警对话框
  Future<void> showWarningDialog(
    BuildContext context,
    WarningLevel level,
  ) async {
    if (level == WarningLevel.critical) {
      await _showCriticalWarning(context);
    } else if (level == WarningLevel.warning) {
      await _showWarningAlert(context);
    }
  }

  /// 显示高风险警告
  Future<void> _showCriticalWarning(BuildContext context) async {
    final profile = await DatabaseService.instance.getUserProfile();
    final emergencyPhone = profile?.emergencyContact ?? '120';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.warning, color: Colors.red[700], size: 48),
        title: const Text(
          '⚠️ 紧急情况预警',
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '根据您描述的情况，建议立即就医！',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '紧急建议：',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• 立即拨打急救电话\n• 保持冷静，不要随意移动\n• 如果有药物，请按医嘱服用',
                    style: TextStyle(color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('稍后'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final phoneUrl = 'tel:$emergencyPhone';
              if (await canLaunchUrl(Uri.parse(phoneUrl))) {
                await launchUrl(Uri.parse(phoneUrl));
              }
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.call),
            label: Text('拨打 $emergencyPhone'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 显示中等风险警告
  Future<void> _showWarningAlert(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.health_and_safety, color: Colors.orange[700], size: 48),
        title: Text(
          '健康提醒',
          style: TextStyle(
            color: Colors.orange[700],
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: const Text(
            '根据您描述的情况，建议您及时就医检查，以确保身体健康。',
            style: TextStyle(color: Colors.black87),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('了解了'),
          ),
        ],
      ),
    );
  }
}

/// 预警等级
enum WarningLevel {
  /// 正常
  normal,
  /// 需要注意
  warning,
  /// 紧急情况
  critical,
}
