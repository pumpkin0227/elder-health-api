import React, { useState } from 'react';
import { View, Text, StyleSheet, ScrollView } from 'react-native';
import { Button, Card, Icon, TextInput } from 'react-native-paper';
import { voiceService } from '../services/voiceService';

interface HomePageProps {
  onStartSymptomFollowup: (question: string) => void;
  onStartQuickScreening: () => void;
}

export const HomePage: React.FC<HomePageProps> = ({
  onStartSymptomFollowup,
  onStartQuickScreening,
}) => {
  const [symptomInput, setSymptomInput] = useState('');
  const [isListening, setIsListening] = useState(false);
  const [isSpeaking, setIsSpeaking] = useState(false);

  const handleStartListening = async () => {
    setIsListening(true);
    try {
      const granted = await voiceService.requestPermissions();
      if (!granted) {
        alert('需要麦克风权限才能使用语音输入');
        setIsListening(false);
        return;
      }

      await voiceService.startListening(
        (transcript) => {
          setSymptomInput(transcript);
        },
        (error) => {
          console.error('语音识别错误:', error);
          setIsListening(false);
        }
      );
    } catch (error) {
      console.error('启动语音识别失败:', error);
      setIsListening(false);
    }
  };

  const handleStopListening = async () => {
    setIsListening(false);
    await voiceService.stopListening();
  };

  const handleSpeakWelcome = async () => {
    if (isSpeaking) {
      await voiceService.stop();
      setIsSpeaking(false);
    } else {
      setIsSpeaking(true);
      await voiceService.speak('您好！欢迎使用健康问诊服务。请问您有什么不舒服吗？');
      setIsSpeaking(false);
    }
  };

  return (
    <ScrollView style={styles.container}>
      <View style={styles.header}>
        <Icon name="heart-pulse" size={64} color="#E53935" />
        <Text style={styles.title}>健康问诊助手</Text>
        <Text style={styles.subtitle}>AI 智能健康评估服务</Text>
      </View>

      <Card style={styles.card}>
        <Card.Content>
          <View style={styles.cardHeader}>
            <Icon name="message-circle" size={24} color="#4A90D9" />
            <Text style={styles.cardTitle}>症状追问</Text>
          </View>
          <Text style={styles.cardDescription}>
            描述您的症状，AI 将通过提问收集信息，帮助您更好地了解健康状况
          </Text>
          
          <View style={styles.inputContainer}>
            <TextInput
              style={styles.input}
              placeholder="请描述您的症状（如：头晕、头痛、脚麻）"
              value={symptomInput}
              onChangeText={setSymptomInput}
              mode="outlined"
              multiline
              numberOfLines={3}
            />
          </View>

          <View style={styles.buttonRow}>
            <Button
              mode="contained"
              icon={isListening ? 'mic-off' : 'mic'}
              onPress={isListening ? handleStopListening : handleStartListening}
              style={styles.button}
              loading={isListening}
            >
              {isListening ? '停止录音' : '语音输入'}
            </Button>
            
            <Button
              mode="elevated"
              icon="arrow-right"
              onPress={() => onStartSymptomFollowup(symptomInput)}
              disabled={!symptomInput.trim()}
              style={styles.button}
            >
              开始问诊
            </Button>
          </View>
        </Card.Content>
      </Card>

      <Card style={styles.card}>
        <Card.Content>
          <View style={styles.cardHeader}>
            <Icon name="clipboard-check" size={24} color="#4CAF50" />
            <Text style={styles.cardTitle}>快速筛查</Text>
          </View>
          <Text style={styles.cardDescription}>
            AI 将根据您的健康档案，提出几个简单问题进行日常健康检查
          </Text>
          
          <Button
            mode="contained"
            icon="refresh-cw"
            onPress={onStartQuickScreening}
            style={styles.screeningButton}
          >
            开始筛查
          </Button>
        </Card.Content>
      </Card>

      <Card style={styles.card}>
        <Card.Content>
          <View style={styles.cardHeader}>
            <Icon name="volume-high" size={24} color="#FF9800" />
            <Text style={styles.cardTitle}>语音助手</Text>
          </View>
          <Text style={styles.cardDescription}>
            点击下方按钮，听听健康助手能为您做什么
          </Text>
          
          <Button
            mode="elevated"
            icon={isSpeaking ? 'pause-circle' : 'play-circle'}
            onPress={handleSpeakWelcome}
            style={styles.screeningButton}
          >
            {isSpeaking ? '暂停' : '播放欢迎语'}
          </Button>
        </Card.Content>
      </Card>

      <View style={styles.footer}>
        <Text style={styles.footerText}>健康问诊仅供参考，不能替代专业医疗诊断</Text>
      </View>
    </ScrollView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#F5F7FA',
    padding: 16,
  },
  header: {
    alignItems: 'center',
    paddingVertical: 32,
  },
  title: {
    fontSize: 24,
    fontWeight: 'bold',
    color: '#333',
    marginTop: 16,
  },
  subtitle: {
    fontSize: 14,
    color: '#666',
    marginTop: 8,
  },
  card: {
    marginBottom: 16,
    elevation: 2,
    borderRadius: 12,
  },
  cardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: 8,
  },
  cardTitle: {
    fontSize: 18,
    fontWeight: 'bold',
    color: '#333',
  },
  cardDescription: {
    fontSize: 14,
    color: '#666',
    lineHeight: 20,
    marginBottom: 16,
  },
  inputContainer: {
    marginBottom: 16,
  },
  input: {
    backgroundColor: '#fff',
  },
  buttonRow: {
    flexDirection: 'row',
    gap: 12,
  },
  button: {
    flex: 1,
  },
  screeningButton: {
    marginTop: 8,
  },
  footer: {
    paddingVertical: 24,
    alignItems: 'center',
  },
  footerText: {
    fontSize: 12,
    color: '#999',
  },
});
