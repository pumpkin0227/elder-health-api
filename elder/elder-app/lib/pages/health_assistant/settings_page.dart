import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:elder_app/services/database_service.dart';

/// 设置页面
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _privacyAccepted = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _privacyAccepted = prefs.getBool('privacy_accepted') ?? false;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionTitle('数据管理'),
                _buildSettingsItem(
                  icon: Icons.file_download,
                  title: '导出对话数据',
                  subtitle: '导出所有对话和健康数据',
                  onTap: _exportData,
                ),
                _buildSettingsItem(
                  icon: Icons.delete_sweep,
                  title: '清除对话历史',
                  subtitle: '清除所有聊天记录',
                  onTap: _clearHistory,
                  textColor: Colors.red,
                ),
                _buildSettingsItem(
                  icon: Icons.delete_forever,
                  title: '删除所有个人数据',
                  subtitle: '删除所有本地数据（不可恢复）',
                  onTap: _deleteAllData,
                  textColor: Colors.red,
                ),
                const SizedBox(height: 24),
                _buildSectionTitle('隐私设置'),
                _buildPrivacyToggle(),
                const SizedBox(height: 24),
                _buildSectionTitle('关于'),
                _buildSettingsItem(
                  icon: Icons.info_outline,
                  title: '版本信息',
                  subtitle: '健康助手 v1.0.0',
                  onTap: () {},
                  showArrow: false,
                ),
                _buildSettingsItem(
                  icon: Icons.privacy_tip,
                  title: '隐私政策',
                  subtitle: '查看隐私政策',
                  onTap: _showPrivacyPolicy,
                ),
              ],
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? textColor,
    bool showArrow = true,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: textColor ?? const Color(0xFFF5A623)),
        title: Text(
          title,
          style: TextStyle(
            color: textColor ?? Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.grey[600]),
        ),
        trailing: showArrow ? const Icon(Icons.chevron_right) : null,
        onTap: onTap,
      ),
    );
  }

  Widget _buildPrivacyToggle() {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        secondary: const Icon(Icons.privacy_tip, color: Color(0xFFF5A623)),
        title: const Text(
          '已接受隐私政策',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _privacyAccepted ? '您已同意我们的隐私政策' : '请查看并同意隐私政策',
        ),
        value: _privacyAccepted,
        onChanged: (value) async {
          if (!value) {
            _showPrivacyPolicy();
          } else {
            setState(() => _privacyAccepted = value);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('privacy_accepted', value);
          }
        },
      ),
    );
  }

  Future<void> _exportData() async {
    try {
      final data = await DatabaseService.instance.exportAllData();
      final jsonData = const JsonEncoder.withIndent('  ').convert(data);

      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/health_data_export.json');
      await file.writeAsString(jsonData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('数据已导出到：${file.path}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认清除'),
        content: const Text('确定要清除所有对话历史吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseService.instance.clearChatHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('对话历史已清除')),
        );
      }
    }
  }

  Future<void> _deleteAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ 警告'),
        content: const Text(
          '确定要删除所有个人数据吗？此操作不可恢复！',
          style: TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseService.instance.deleteAllUserData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('所有数据已删除')),
        );
      }
    }
  }

  Future<void> _showPrivacyPolicy() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('隐私政策'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '隐私保护说明',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 12),
              Text(
                '1. 数据本地存储：您的所有健康数据、对话记录等信息都只会存储在您的本地设备上，不会上传到任何服务器。\n\n'
                '2. 数据加密：我们承诺保护您的个人隐私安全。\n\n'
                '3. 数据控制：您可以随时导出、清除或删除所有个人数据。\n\n'
                '4. 第三方服务：如使用在线AI服务，部分对话内容可能会发送给AI服务商用于生成回答，但不会用于其他用途。',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('privacy_accepted', true);
              setState(() => _privacyAccepted = true);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('我同意'),
          ),
        ],
      ),
    );
  }
}