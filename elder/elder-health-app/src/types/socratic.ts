export interface QAPair {
  question: string;
  answer?: string;
  question_order: number;
  thinking_time?: number;
  created_at: string;
}

export interface SocraticSession {
  session_id: string;
  user_id: string;
  mode: 'symptom_followup' | 'quick_screening';
  original_question?: string;
  symptom_type?: string;
  status: 'active' | 'completed' | 'cancelled';
  qa_pairs: QAPair[];
  risk_flags: string[];
  summary?: string;
  recommended_action?: string;
  is_completed: boolean;
  pushed_to_child: boolean;
  created_at: string;
  updated_at?: string;
}

export interface UserContext {
  user_id: string;
  user_name?: string;
  diseases: string[];
  medications: string[];
  allergies: string[];
  age?: number;
  gender?: string;
  notes?: string;
  updated_at: string;
}

export interface StartSessionRequest {
  user_id: string;
  original_question?: string;
  mode: 'symptom_followup' | 'quick_screening';
}

export interface StartSessionResponse {
  session_id: string;
  first_question: string;
  symptom_type?: string;
}

export interface AnswerRequest {
  session_id: string;
  answer: string;
  thinking_time?: number;
}

export interface AnswerResponse {
  next_question?: string;
  is_completed: boolean;
  risk_flags: string[];
  summary?: string;
  recommended_action?: string;
  needs_push: boolean;
}

export interface SessionDetailResponse {
  session: SocraticSession;
  qa_pairs: QAPair[];
}

export interface UserContextRequest {
  user_id: string;
  user_name?: string;
  diseases?: string[];
  medications?: string[];
  allergies?: string[];
  age?: number;
  gender?: string;
  notes?: string;
}

export const RISK_NAMES: Record<string, string> = {
  fall_risk: '跌倒风险',
  cognitive_risk: '认知下降风险',
  medication_risk: '药物副作用风险',
  emergency: '紧急情况',
};

export const SYMPTOM_TYPES: Record<string, string> = {
  headache: '头痛',
  dizziness: '头晕',
  foot_numbness: '脚麻',
  chest_pain: '胸痛',
  joint_pain: '关节痛',
  back_pain: '背痛',
  general: '一般症状',
};
