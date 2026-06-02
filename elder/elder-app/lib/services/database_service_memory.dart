import 'package:elder_app/models/user_profile.dart';
import 'package:elder_app/models/chat_message.dart';
import 'package:elder_app/models/health_record.dart';
import 'package:elder_app/models/feedback_record.dart';
import 'package:elder_app/services/database_service_interface.dart';

/// 内存数据库服务实现（用于 Web 平台）
class MemoryDatabaseService implements DatabaseServiceInterface {
  static final MemoryDatabaseService _instance = MemoryDatabaseService._internal();
  factory MemoryDatabaseService() => _instance;
  MemoryDatabaseService._internal();

  UserProfile? _userProfile;
  final List<ChatMessage> _chatMessages = [];
  final List<HealthRecord> _healthRecords = [];
  final List<FeedbackRecord> _feedbackRecords = [];
  int _nextId = 1;

  @override
  Future<UserProfile?> getUserProfile() async {
    return _userProfile;
  }

  @override
  Future<int> saveUserProfile(UserProfile profile) async {
    profile.id = profile.id ?? _nextId++;
    profile.createdAt = profile.createdAt ?? DateTime.now().millisecondsSinceEpoch;
    profile.updatedAt = DateTime.now().millisecondsSinceEpoch;
    _userProfile = profile;
    return profile.id!;
  }

  @override
  Future<int> saveChatMessage(ChatMessage message) async {
    message.id = message.id ?? _nextId++;
    _chatMessages.add(message);
    return message.id!;
  }

  @override
  Future<void> saveChatMessages(List<ChatMessage> messages) async {
    for (final message in messages) {
      await saveChatMessage(message);
    }
  }

  @override
  Future<List<ChatMessage>> getRecentMessages({int limit = 20}) async {
    final sorted = List<ChatMessage>.from(_chatMessages)..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    if (sorted.length > limit) {
      return sorted.sublist(sorted.length - limit) as List<ChatMessage>;
    }
    return sorted;
  }

  @override
  Future<int> clearChatHistory() async {
    final count = _chatMessages.length;
    _chatMessages.clear();
    return count;
  }

  @override
  Future<int> saveHealthRecord(HealthRecord record) async {
    record.id = record.id ?? _nextId++;
    _healthRecords.add(record);
    return record.id!;
  }

  @override
  Future<List<HealthRecord>> getHealthRecords(String type, {int limit = 30}) async {
    final filtered = _healthRecords
        .where((r) => r.type == type)
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (filtered.length > limit) {
      return filtered.sublist(0, limit) as List<HealthRecord>;
    }
    return filtered;
  }

  @override
  Future<List<HealthRecord>> getAllHealthRecords({int limit = 100}) async {
    final sorted = List<HealthRecord>.from(_healthRecords)..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (sorted.length > limit) {
      return sorted.sublist(0, limit) as List<HealthRecord>;
    }
    return sorted;
  }

  @override
  Future<int> saveFeedback(FeedbackRecord feedback) async {
    feedback.id = feedback.id ?? _nextId++;
    _feedbackRecords.add(feedback);
    return feedback.id!;
  }

  @override
  Future<Map<String, int>> getFeedbackStats() async {
    final helpful = _feedbackRecords.where((f) => f.isHelpful).length;
    final notHelpful = _feedbackRecords.where((f) => !f.isHelpful).length;
    return {'helpful': helpful, 'notHelpful': notHelpful};
  }

  @override
  Future<Map<String, dynamic>> exportAllData() async {
    return {
      'exportDate': DateTime.now().toIso8601String(),
      'userProfile': _userProfile?.toMap(),
      'chatMessages': _chatMessages.map((m) => m.toMap()).toList(),
      'healthRecords': _healthRecords.map((r) => r.toMap()).toList(),
    };
  }

  @override
  Future<void> deleteAllUserData() async {
    _userProfile = null;
    _chatMessages.clear();
    _healthRecords.clear();
    _feedbackRecords.clear();
    _nextId = 1;
  }
}
