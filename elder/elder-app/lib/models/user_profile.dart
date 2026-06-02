/// 用户健康档案数据模型
class UserProfile {
  int? id;
  String? userId;
  int? age;
  String? gender;
  List<String>? knownConditions;
  List<String>? allergies;
  String? emergencyContact;
  int? createdAt;
  int? updatedAt;

  UserProfile({
    this.id,
    this.userId,
    this.age,
    this.gender,
    this.knownConditions,
    this.allergies,
    this.emergencyContact,
    this.createdAt,
    this.updatedAt,
  });

  /// 从 Map 转换为对象
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'],
      userId: map['user_id'],
      age: map['age'],
      gender: map['gender'],
      knownConditions: map['known_conditions'] != null
          ? (map['known_conditions'] as String)
              .split(',')
              .where((s) => s.isNotEmpty)
              .toList()
          : null,
      allergies: map['allergies'] != null
          ? (map['allergies'] as String)
              .split(',')
              .where((s) => s.isNotEmpty)
              .toList()
          : null,
      emergencyContact: map['emergency_contact'],
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }

  /// 转换为 Map 用于数据库存储
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'age': age,
      'gender': gender,
      'known_conditions': knownConditions?.join(','),
      'allergies': allergies?.join(','),
      'emergency_contact': emergencyContact,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  /// 转换为 JSON 用于 API 传输
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'age': age,
      'gender': gender,
      'known_conditions': knownConditions,
      'allergies': allergies,
      'emergency_contact': emergencyContact,
    };
  }

  /// 生成上下文提示词，用于个性化回答
  String toContextPrompt() {
    final buffer = StringBuffer();

    if (age != null) {
      buffer.writeln('用户年龄：$age岁');
    }
    if (gender != null) {
      buffer.writeln('用户性别：$gender');
    }
    if (knownConditions != null && knownConditions!.isNotEmpty) {
      buffer.writeln('已知疾病：${knownConditions!.join('、')}');
    }
    if (allergies != null && allergies!.isNotEmpty) {
      buffer.writeln('过敏药物：${allergies!.join('、')}');
    }

    return buffer.toString();
  }

  UserProfile copyWith({
    int? id,
    int? age,
    String? gender,
    List<String>? knownConditions,
    List<String>? allergies,
    String? emergencyContact,
    int? createdAt,
    int? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      knownConditions: knownConditions ?? this.knownConditions,
      allergies: allergies ?? this.allergies,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
