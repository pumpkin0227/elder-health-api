import axios from 'axios';
import type {
  StartSessionRequest,
  StartSessionResponse,
  AnswerRequest,
  AnswerResponse,
  UserContext,
  UserContextRequest,
  SessionDetailResponse,
  SocraticSession,
} from '../types/socratic';

const BASE_URL = 'http://localhost:8000';

const api = axios.create({
  baseURL: BASE_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

export const socraticService = {
  startSession: async (
    userId: string,
    question: string,
    mode: 'symptom_followup' | 'quick_screening'
  ): Promise<StartSessionResponse> => {
    const request: StartSessionRequest = {
      user_id: userId,
      original_question: question,
      mode,
    };
    const response = await api.post('/api/socratic/start', request);
    return response.data;
  },

  submitAnswer: async (
    sessionId: string,
    answer: string,
    thinkingTime?: number
  ): Promise<AnswerResponse> => {
    const request: AnswerRequest = {
      session_id: sessionId,
      answer,
      thinking_time: thinkingTime,
    };
    const response = await api.post('/api/socratic/answer', request);
    return response.data;
  },

  getSession: async (sessionId: string): Promise<SessionDetailResponse> => {
    const response = await api.get(`/api/socratic/session/${sessionId}`);
    return response.data;
  },

  getUserSessions: async (userId: string): Promise<SocraticSession[]> => {
    const response = await api.get(`/api/socratic/user/${userId}/sessions`);
    return response.data;
  },

  createUserContext: async (data: UserContextRequest): Promise<UserContext> => {
    const response = await api.post('/api/socratic/user-context', data);
    return response.data;
  },

  getUserContext: async (userId: string): Promise<UserContext | null> => {
    try {
      const response = await api.get(`/api/socratic/user-context/${userId}`);
      return response.data;
    } catch {
      return null;
    }
  },
};
