class SocraticSession {
  final String sessionId;
  final String mode;
  final String userId;
  final String? userName;
  final String? originalQuestion;
  final String? symptomType;
  final String status;
  final String? summary;
  final List<String>? riskFlags;
  final String? recommendedAction;
  final DateTime createdAt;
  final DateTime? completedAt;

  SocraticSession({
    required this.sessionId,
    required this.mode,
    required this.userId,
    this.userName,
    this.originalQuestion,
    this.symptomType,
    required this.status,
    this.summary,
    this.riskFlags,
    this.recommendedAction,
    required this.createdAt,
    this.completedAt,
  });

  factory SocraticSession.fromJson(Map<String, dynamic> json) {
    return SocraticSession(
      sessionId: json['session_id'] ?? '',
      mode: json['mode'] ?? 'symptom_followup',
      userId: json['user_id'] ?? '',
      userName: json['user_name'],
      originalQuestion: json['original_question'],
      symptomType: json['symptom_type'],
      status: json['status'] ?? 'active',
      summary: json['summary'],
      riskFlags: json['risk_flags'] != null
          ? List<String>.from(json['risk_flags'])
          : null,
      recommendedAction: json['recommended_action'],
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
    );
  }

  bool get isCompleted => status == 'completed';
  bool get hasRisk => riskFlags != null && riskFlags!.isNotEmpty;
}

class QAPair {
  final int? id;
  final String? sessionId;
  final String question;
  final String? answer;
  final int? answerDelayMs;
  final int questionOrder;
  final DateTime createdAt;

  QAPair({
    this.id,
    this.sessionId,
    required this.question,
    this.answer,
    this.answerDelayMs,
    required this.questionOrder,
    required this.createdAt,
  });

  factory QAPair.fromJson(Map<String, dynamic> json) {
    return QAPair(
      id: json['id'],
      sessionId: json['session_id'],
      question: json['question'] ?? '',
      answer: json['answer'],
      answerDelayMs: json['answer_delay_ms'],
      questionOrder: json['question_order'] ?? 0,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'question': question,
      'answer': answer,
      'question_order': questionOrder,
      'answer_delay_ms': answerDelayMs,
    };
  }
}

class UserContext {
  final String userId;
  final List<String> diseases;
  final List<String> medications;
  final List<String> allergies;
  final int? age;
  final String? gender;
  final String? notes;
  final DateTime updatedAt;

  UserContext({
    required this.userId,
    required this.diseases,
    required this.medications,
    this.allergies = const [],
    this.age,
    this.gender,
    this.notes,
    required this.updatedAt,
  });

  factory UserContext.fromJson(Map<String, dynamic> json) {
    return UserContext(
      userId: json['user_id'] ?? '',
      diseases: json['diseases'] != null
          ? List<String>.from(json['diseases'])
          : [],
      medications: json['medications'] != null
          ? List<String>.from(json['medications'])
          : [],
      allergies: json['allergies'] != null
          ? List<String>.from(json['allergies'])
          : [],
      age: json['age'],
      gender: json['gender'],
      notes: json['notes'],
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'diseases': diseases,
      'medications': medications,
      'allergies': allergies,
      'age': age,
      'gender': gender,
      'notes': notes,
    };
  }
}

class StartSessionResponse {
  final String sessionId;
  final String firstQuestion;
  final String? symptomType;

  StartSessionResponse({
    required this.sessionId,
    required this.firstQuestion,
    this.symptomType,
  });

  factory StartSessionResponse.fromJson(Map<String, dynamic> json) {
    return StartSessionResponse(
      sessionId: json['session_id'] ?? '',
      firstQuestion: json['first_question'] ?? '',
      symptomType: json['symptom_type'],
    );
  }
}

class AnswerResponse {
  final String? nextQuestion;
  final bool isCompleted;
  final String? summary;
  final List<String>? riskFlags;
  final String? recommendedAction;
  final bool needsPush;

  AnswerResponse({
    this.nextQuestion,
    required this.isCompleted,
    this.summary,
    this.riskFlags,
    this.recommendedAction,
    this.needsPush = false,
  });

  factory AnswerResponse.fromJson(Map<String, dynamic> json) {
    return AnswerResponse(
      nextQuestion: json['next_question'],
      isCompleted: json['is_completed'] ?? false,
      summary: json['summary'],
      riskFlags: json['risk_flags'] != null
          ? List<String>.from(json['risk_flags'])
          : null,
      recommendedAction: json['recommended_action'],
      needsPush: json['needs_push'] ?? false,
    );
  }
}

class ScreeningQuestionsResponse {
  final List<String> questions;
  final String? sessionId;

  ScreeningQuestionsResponse({
    required this.questions,
    this.sessionId,
  });

  factory ScreeningQuestionsResponse.fromJson(Map<String, dynamic> json) {
    return ScreeningQuestionsResponse(
      questions: List<String>.from(json['questions'] ?? []),
      sessionId: json['session_id'],
    );
  }
}

class SessionDetailResponse {
  final String sessionId;
  final String userId;
  final String mode;
  final String? originalQuestion;
  final String? symptomType;
  final List<QAPair> qaPairs;
  final List<String> riskFlags;
  final String summary;
  final String recommendedAction;
  final bool isCompleted;
  final bool pushedToChild;
  final DateTime createdAt;

  SessionDetailResponse({
    required this.sessionId,
    required this.userId,
    required this.mode,
    this.originalQuestion,
    this.symptomType,
    required this.qaPairs,
    required this.riskFlags,
    required this.summary,
    required this.recommendedAction,
    required this.isCompleted,
    required this.pushedToChild,
    required this.createdAt,
  });

  factory SessionDetailResponse.fromJson(Map<String, dynamic> json) {
    return SessionDetailResponse(
      sessionId: json['session_id'] ?? '',
      userId: json['user_id'] ?? '',
      mode: json['mode'] ?? 'symptom_followup',
      originalQuestion: json['original_question'],
      symptomType: json['symptom_type'],
      qaPairs: (json['qa_pairs'] as List? ?? [])
          .map((e) => QAPair.fromJson(e))
          .toList(),
      riskFlags: json['risk_flags'] != null
          ? List<String>.from(json['risk_flags'])
          : [],
      summary: json['summary'] ?? '',
      recommendedAction: json['recommended_action'] ?? '',
      isCompleted: json['is_completed'] ?? false,
      pushedToChild: json['pushed_to_child'] ?? false,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }
}
