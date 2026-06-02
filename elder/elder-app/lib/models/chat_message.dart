/// 聊天消息数据模型
class ChatMessage {
  int? id;
  String role;
  String content;
  int timestamp;
  String? sessionId;
  int? feedbackId;
  String? intent;
  double? confidence;
  List<String>? sources;
  String? warningLevel;

  ChatMessage({
    this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.sessionId,
    this.feedbackId,
    this.intent,
    this.confidence,
    this.sources,
    this.warningLevel,
  });

  /// 从 Map 转换为对象
  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'],
      role: map['role'],
      content: map['content'],
      timestamp: map['timestamp'],
      sessionId: map['session_id'],
    );
  }

  /// 转换为 Map 用于数据库存储
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'role': role,
      'content': content,
      'timestamp': timestamp,
      'session_id': sessionId,
    };
  }

  /// 是否为用户消息
  bool get isUser => role == 'user';

  /// 是否为助手消息
  bool get isAssistant => role == 'assistant';

  /// 获取时间
  DateTime get time => DateTime.fromMillisecondsSinceEpoch(timestamp);

  ChatMessage copyWith({
    int? id,
    String? role,
    String? content,
    int? timestamp,
    String? sessionId,
    int? feedbackId,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      sessionId: sessionId ?? this.sessionId,
      feedbackId: feedbackId ?? this.feedbackId,
    );
  }
}
