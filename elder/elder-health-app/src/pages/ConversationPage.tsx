import React, { useState, useEffect, useRef } from 'react';
import { View, Text, StyleSheet, ScrollView, Alert } from 'react-native';
import { Button, TextInput, Icon, ProgressBar } from 'react-native-paper';
import { VoiceChatBubble } from '../components/VoiceChatBubble';
import { RiskAlertCard } from '../components/RiskAlertCard';
import { socraticService } from '../services/socraticService';
import { voiceService } from '../services/voiceService';

interface Message {
  id: string;
  text: string;
  isAI: boolean;
  isSpeaking?: boolean;
  isListening?: boolean;
}

interface ConversationPageProps {
  route: {
    params: {
      question: string;
      mode: 'symptom_followup' | 'quick_screening';
    };
  };
  navigation: {
    goBack: () => void;
  };
}

const USER_ID = 'test001';

export const ConversationPage: React.FC<ConversationPageProps> = ({ route, navigation }) => {
  const [messages, setMessages] = useState<Message[]>([]);
  const [currentQuestion, setCurrentQuestion] = useState('');
  const [answer, setAnswer] = useState('');
  const [isListening, setIsListening] = useState(false);
  const [isSpeaking, setIsSpeaking] = useState(false);
  const [isCompleted, setIsCompleted] = useState(false);
  const [riskFlags, setRiskFlags] = useState<string[]>([]);
  const [summary, setSummary] = useState('');
  const [recommendedAction, setRecommendedAction] = useState('');
  const [progress, setProgress] = useState(0);
  const [sessionId, setSessionId] = useState('');
  const scrollRef = useRef<ScrollView>(null);

  const scrollToBottom = () => {
    setTimeout(() => {
      scrollRef.current?.scrollToEnd({ animated: true });
    }, 300);
  };

  const handleSpeak = async (text: string) => {
    if (isSpeaking) {
      await voiceService.stop();
      setIsSpeaking(false);
      setMessages(prev => prev.map(m => ({ ...m, isSpeaking: false })));
    } else {
      setIsSpeaking(true);
      setMessages(prev => prev.map(m => ({ ...m, isSpeaking: m.text === text })));
      await voiceService.speak(text);
      setIsSpeaking(false);
      setMessages(prev => prev.map(m => ({ ...m, isSpeaking: false })));
    }
  };

  useEffect(() => {
    const startSession = async () => {
      try {
        const response = await socraticService.startSession(
          USER_ID,
          route.params.question,
          route.params.mode
        );
        
        setSessionId(response.session_id);
        setCurrentQuestion(response.first_question);
        setMessages([
          {
            id: '1',
            text: response.first_question,
            isAI: true,
          },
        ]);
        setProgress(1);
        
        await voiceService.speak(response.first_question);
      } catch (error) {
        console.error('启动会话失败:', error);
        Alert.alert('错误', '无法启动问诊会话，请稍后重试');
        navigation.goBack();
      }
    };
    
    startSession();
  }, []);

  useEffect(() => {
    scrollToBottom();
  }, [messages]);

  const handleStartListening = async () => {
    setIsListening(true);
    setMessages(prev => [
      ...prev,
      { id: `user-${Date.now()}`, text: '', isAI: false, isListening: true },
    ]);

    try {
      const granted = await voiceService.requestPermissions();
      if (!granted) {
        alert('需要麦克风权限才能使用语音输入');
        setIsListening(false);
        setMessages(prev => prev.slice(0, -1));
        return;
      }

      await voiceService.startListening(
        (transcript) => {
          setAnswer(transcript);
        },
        (error) => {
          console.error('语音识别错误:', error);
          setIsListening(false);
          setMessages(prev => prev.slice(0, -1));
        }
      );
    } catch (error) {
      console.error('启动语音识别失败:', error);
      setIsListening(false);
      setMessages(prev => prev.slice(0, -1));
    }
  };

  const handleStopListening = async () => {
    setIsListening(false);
    await voiceService.stopListening();
    setMessages(prev => prev.map(m => ({ ...m, isListening: false })));
  };

  const handleSubmitAnswer = async () => {
    if (!answer.trim()) return;

    const thinkingTime = Math.random() * 3 + 1;

    setMessages(prev => [
      ...prev.filter(m => !m.isListening),
      { id: `user-${Date.now()}`, text: answer, isAI: false },
    ]);

    try {
      const response = await socraticService.submitAnswer(
        sessionId,
        answer,
        thinkingTime
      );

      setProgress(prev => Math.min(prev + 1, 5));
      setAnswer('');

      if (response.is_completed) {
        setIsCompleted(true);
        setRiskFlags(response.risk_flags);
        setSummary(response.summary || '');
        setRecommendedAction(response.recommended_action || '');

        const summaryMessage = response.summary || '问诊已完成';
        setMessages(prev => [
          ...prev,
          { id: `ai-${Date.now()}`, text: summaryMessage, isAI: true },
        ]);

        await voiceService.speak(summaryMessage);
      } else if (response.next_question) {
        setCurrentQuestion(response.next_question);
        setMessages(prev => [
          ...prev,
          { id: `ai-${Date.now()}`, text: response.next_question, isAI: true },
        ]);

        await voiceService.speak(response.next_question);
      }
    } catch (error) {
      console.error('提交回答失败:', error);
      Alert.alert('错误', '提交回答失败，请稍后重试');
    }
  };

  return (
    <View style={styles.container}>
      <View style={styles.header}>
        <Icon
          name="arrow-left"
          size={24}
          onPress={navigation.goBack}
          style={styles.backButton}
        />
        <Text style={styles.headerTitle}>
          {route.params.mode === 'symptom_followup' ? '症状问诊' : '快速筛查'}
        </Text>
        <View style={styles.progressContainer}>
          <Text style={styles.progressText}>{progress}/5</Text>
        </View>
      </View>

      <ProgressBar progress={progress / 5} style={styles.progressBar} />

      <ScrollView ref={scrollRef} style={styles.messagesContainer}>
        {messages.map((message) => (
          <VoiceChatBubble
            key={message.id}
            isAI={message.isAI}
            text={message.text}
            isSpeaking={message.isSpeaking}
            onSpeak={message.isAI ? () => handleSpeak(message.text) : undefined}
            isListening={message.isListening}
          />
        ))}
      </ScrollView>

      {isCompleted ? (
        <RiskAlertCard
          riskFlags={riskFlags}
          summary={summary}
          recommendedAction={recommendedAction}
        />
      ) : (
        <View style={styles.inputContainer}>
          <TextInput
            style={styles.input}
            placeholder="请输入您的回答..."
            value={answer}
            onChangeText={setAnswer}
            mode="outlined"
            onSubmitEditing={handleSubmitAnswer}
          />
          <View style={styles.buttonRow}>
            <Button
              mode="contained"
              icon={isListening ? 'mic-off' : 'mic'}
              onPress={isListening ? handleStopListening : handleStartListening}
              style={styles.button}
              loading={isListening}
            >
              {isListening ? '停止' : '语音'}
            </Button>
            <Button
              mode="elevated"
              icon="send"
              onPress={handleSubmitAnswer}
              disabled={!answer.trim() || isListening}
              style={styles.button}
            >
              发送
            </Button>
          </View>
        </View>
      )}

      {isCompleted && (
        <View style={styles.completedButtons}>
          <Button mode="contained" onPress={navigation.goBack} style={styles.completedButton}>
            返回首页
          </Button>
        </View>
      )}
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#F5F7FA',
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: 16,
    backgroundColor: '#fff',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.1,
  },
  backButton: {
    padding: 8,
  },
  headerTitle: {
    flex: 1,
    fontSize: 18,
    fontWeight: 'bold',
    textAlign: 'center',
  },
  progressContainer: {
    padding: 8,
  },
  progressText: {
    fontSize: 14,
    color: '#666',
  },
  progressBar: {
    height: 4,
    backgroundColor: '#E0E0E0',
  },
  messagesContainer: {
    flex: 1,
    padding: 16,
  },
  inputContainer: {
    backgroundColor: '#fff',
    padding: 16,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: -2 },
    shadowOpacity: 0.1,
  },
  input: {
    marginBottom: 12,
    backgroundColor: '#F5F7FA',
  },
  buttonRow: {
    flexDirection: 'row',
    gap: 12,
  },
  button: {
    flex: 1,
  },
  completedButtons: {
    padding: 16,
    backgroundColor: '#fff',
  },
  completedButton: {
    width: '100%',
  },
});
