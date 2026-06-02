/// 健康记录数据模型
class HealthRecord {
  int? id;
  String type;
  String value;
  String? unit;
  int timestamp;
  String? notes;

  HealthRecord({
    this.id,
    required this.type,
    required this.value,
    this.unit,
    required this.timestamp,
    this.notes,
  });

  /// 从 Map 转换为对象
  factory HealthRecord.fromMap(Map<String, dynamic> map) {
    return HealthRecord(
      id: map['id'],
      type: map['type'],
      value: map['value'],
      unit: map['unit'],
      timestamp: map['timestamp'],
      notes: map['notes'],
    );
  }

  /// 转换为 Map 用于数据库存储
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'value': value,
      'unit': unit,
      'timestamp': timestamp,
      'notes': notes,
    };
  }

  /// 获取时间
  DateTime get time => DateTime.fromMillisecondsSinceEpoch(timestamp);

  HealthRecord copyWith({
    int? id,
    String? type,
    String? value,
    String? unit,
    int? timestamp,
    String? notes,
  }) {
    return HealthRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      timestamp: timestamp ?? this.timestamp,
      notes: notes ?? this.notes,
    );
  }
}
