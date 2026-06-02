import * as Speech from 'expo-speech';

export const voiceService = {
  speak: async (text: string, options?: { rate?: number; pitch?: number }) => {
    const voiceOptions: Speech.SpeakOptions = {
      rate: options?.rate || 0.8,
      pitch: options?.pitch || 1.0,
      language: 'zh-CN',
    };
    await Speech.speak(text, voiceOptions);
  },

  stop: () => {
    Speech.stop();
  },

  isSpeaking: () => {
    return Speech.isSpeakingAsync();
  },

  requestPermissions: async () => {
    return true; // 简化实现
  },

  startListening: async (
    onResult: (transcript: string) => void,
    onError?: (error: string) => void
  ) => {
    // 简化实现：语音识别暂时不可用，使用文字输入
    onError?.('语音识别功能暂时不可用，请使用文字输入');
  },

  stopListening: async () => {
    // 不需要实现
  },

  isAvailable: async () => {
    return true;
  },
};
