/// 反馈记录数据模型
class FeedbackRecord {
  int? id;
  int? messageId;
  bool isHelpful;
  String? comments;
  int timestamp;

  FeedbackRecord({
    this.id,
    this.messageId,
    required this.isHelpful,
    this.comments,
    required this.timestamp,
  });

  /// 从 Map 转换为对象
  factory FeedbackRecord.fromMap(Map<String, dynamic> map) {
    return FeedbackRecord(
      id: map['id'],
      messageId: map['message_id'],
      isHelpful: map['is_helpful'] == 1,
      comments: map['comments'],
      timestamp: map['timestamp'],
    );
  }

  /// 转换为 Map 用于数据库存储
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'message_id': messageId,
      'is_helpful': isHelpful ? 1 : 0,
      'comments': comments,
      'timestamp': timestamp,
    };
  }

  /// 获取时间
  DateTime get time => DateTime.fromMillisecondsSinceEpoch(timestamp);

  FeedbackRecord copyWith({
    int? id,
    int? messageId,
    bool? isHelpful,
    String? comments,
    int? timestamp,
  }) {
    return FeedbackRecord(
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      isHelpful: isHelpful ?? this.isHelpful,
      comments: comments ?? this.comments,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
