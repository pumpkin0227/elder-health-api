import 'package:elder_app/models/user_profile.dart';
import 'package:elder_app/models/chat_message.dart';
import 'package:elder_app/models/health_record.dart';
import 'package:elder_app/models/feedback_record.dart';

/// 数据库服务接口
abstract class DatabaseServiceInterface {
  /// 获取用户档案
  Future<UserProfile?> getUserProfile();

  /// 保存用户档案
  Future<int> saveUserProfile(UserProfile profile);

  /// 保存单条消息
  Future<int> saveChatMessage(ChatMessage message);

  /// 批量保存消息
  Future<void> saveChatMessages(List<ChatMessage> messages);

  /// 获取最近的对话历史
  Future<List<ChatMessage>> getRecentMessages({int limit = 20});

  /// 清除所有对话历史
  Future<int> clearChatHistory();

  /// 保存健康记录
  Future<int> saveHealthRecord(HealthRecord record);

  /// 获取健康记录（按类型）
  Future<List<HealthRecord>> getHealthRecords(String type, {int limit = 30});

  /// 获取所有健康记录
  Future<List<HealthRecord>> getAllHealthRecords({int limit = 100});

  /// 保存反馈
  Future<int> saveFeedback(FeedbackRecord feedback);

  /// 获取反馈统计
  Future<Map<String, int>> getFeedbackStats();

  /// 导出所有数据为JSON
  Future<Map<String, dynamic>> exportAllData();

  /// 清除所有个人数据
  Future<void> deleteAllUserData();
}
