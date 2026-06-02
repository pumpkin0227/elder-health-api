import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/socratic_models.dart';
import '../../services/socratic_service.dart';
import '../../widgets/risk_alert_card.dart';

class ChildAlertPage extends StatefulWidget {
  final String childUserId;
  final String? elderId;

  const ChildAlertPage({
    Key? key,
    required this.childUserId,
    this.elderId,
  }) : super(key: key);

  @override
  State<ChildAlertPage> createState() => _ChildAlertPageState();
}

class _ChildAlertPageState extends State<ChildAlertPage> {
  final SocraticService _socraticService = SocraticService();
  
  List<SessionDetailResponse> _sessions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final sessions = await _socraticService.getUserSessions(
        widget.elderId ?? widget.childUserId,
        limit: 20,
      );

      setState(() {
        _sessions = sessions.where((s) => s.riskFlags.isNotEmpty || s.isCompleted).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _callElder(String elderName) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: '123456789');
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        _showMessage('无法拨打电话');
      }
    } catch (e) {
      _showMessage('拨打电话失败: $e');
    }
  }

  Future<void> _suggestHospital(String elderName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('建议就医'),
        content: Text('确定要提醒 ${elderName} 去医院检查吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _showMessage('已发送就医提醒');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _viewSessionDetails(SessionDetailResponse session) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionDetailPage(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('健康预警'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAlerts,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
            const SizedBox(height: 16),
            Text(
              '加载失败',
              style: TextStyle(fontSize: 18, color: Colors.grey[700]),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadAlerts,
              icon: const Icon(Icons.refresh),
              label: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (_sessions.isEmpty) {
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
              '暂无健康预警',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '老人的健康状况良好',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAlerts,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _sessions.length,
        itemBuilder: (context, index) {
          final session = _sessions[index];
          return _buildAlertCard(session);
        },
      ),
    );
  }

  Widget _buildAlertCard(SessionDetailResponse session) {
    final elderName = '老人'; // 可以从用户信息中获取
    final hasRisk = session.riskFlags.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: hasRisk ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: hasRisk
            ? BorderSide(
                color: _getHighestSeverityColor(session.riskFlags),
                width: 2,
              )
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _viewSessionDetails(session),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _getModeIcon(session.mode),
                    color: _getModeColor(session.mode),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getModeName(session.mode),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _formatTime(session.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasRisk)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _getHighestSeverityColor(session.riskFlags),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${session.riskFlags.length} 项风险',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              if (session.originalQuestion != null &&
                  session.originalQuestion!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '主诉: ${session.originalQuestion}',
                  style: const TextStyle(fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (session.symptomType != null &&
                  session.symptomType!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Chip(
                  label: Text(
                    _getSymptomLabel(session.symptomType!),
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: Colors.blue.withOpacity(0.1),
                ),
              ],
              if (hasRisk) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: session.riskFlags.map((flag) {
                    return Chip(
                      label: Text(
                        _getRiskLabel(flag),
                        style: TextStyle(
                          fontSize: 12,
                          color: _getRiskColor(flag),
                        ),
                      ),
                      backgroundColor: _getRiskColor(flag).withOpacity(0.1),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _callElder(elderName),
                      icon: const Icon(Icons.phone, size: 18),
                      label: const Text('联系'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _suggestHospital(elderName),
                      icon: const Icon(Icons.local_hospital, size: 18),
                      label: const Text('建议就医'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getHighestSeverityColor(List<String> risks) {
    if (risks.contains('emergency')) return Colors.red;
    if (risks.contains('fall_risk')) return Colors.orange;
    if (risks.contains('cognitive_risk')) return Colors.purple;
    if (risks.contains('medication_risk')) return Colors.blue;
    return Colors.yellow[800]!;
  }

  IconData _getModeIcon(String mode) {
    return mode == 'screening' ? Icons.schedule : Icons.chat;
  }

  Color _getModeColor(String mode) {
    return mode == 'screening' ? Colors.blue : Colors.green;
  }

  String _getModeName(String mode) {
    return mode == 'screening' ? '每日筛查' : '症状问诊';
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
        return '紧急情况';
      default:
        return risk;
    }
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

  String _getSymptomLabel(String type) {
    switch (type) {
      case 'headache':
        return '头痛';
      case 'dizziness':
        return '头晕';
      case 'foot_numbness':
        return '脚麻';
      case 'chest_pain':
        return '胸痛';
      case 'joint_pain':
        return '关节痛';
      case 'back_pain':
        return '背痛';
      default:
        return type;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}分钟前';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}小时前';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}天前';
    } else {
      return '${time.month}/${time.day} ${time.hour}:${time.minute.toString().padLeft(2, '0')}';
    }
  }
}

class SessionDetailPage extends StatelessWidget {
  final SessionDetailResponse session;

  const SessionDetailPage({
    Key? key,
    required this.session,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('问诊详情'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 16),
            _buildQAList(),
            if (session.summary.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSummaryCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  session.mode == 'screening' ? Icons.schedule : Icons.chat,
                  color: session.mode == 'screening' ? Colors.blue : Colors.green,
                ),
                const SizedBox(width: 8),
                Text(
                  session.mode == 'screening' ? '每日筛查' : '症状问诊',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            _buildInfoRow('时间', _formatDateTime(session.createdAt)),
            if (session.originalQuestion != null &&
                session.originalQuestion!.isNotEmpty)
              _buildInfoRow('主诉', session.originalQuestion!),
            if (session.symptomType != null && session.symptomType!.isNotEmpty)
              _buildInfoRow('症状类型', session.symptomType!),
            _buildInfoRow('状态', session.isCompleted ? '已完成' : '进行中'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Widget _buildQAList() {
    if (session.qaPairs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '问答记录',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),
            ...session.qaPairs.asMap().entries.map((entry) {
              final index = entry.key;
              final qa = entry.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '问:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(qa.question),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (qa.answer != null && qa.answer!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 32, top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '答:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            Text(qa.answer!),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      color: Colors.orange.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  '总结与建议',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            Text(session.summary),
            if (session.recommendedAction.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  session.recommendedAction,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime time) {
    return '${time.year}/${time.month}/${time.day} ${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }
}
