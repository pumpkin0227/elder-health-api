import React from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';
import { IconButton } from 'react-native-paper';

interface VoiceChatBubbleProps {
  isAI: boolean;
  text: string;
  isSpeaking?: boolean;
  onSpeak?: () => void;
  isListening?: boolean;
}

export const VoiceChatBubble: React.FC<VoiceChatBubbleProps> = ({
  isAI,
  text,
  isSpeaking,
  onSpeak,
  isListening,
}) => {
  return (
    <View style={[styles.container, isAI ? styles.aiContainer : styles.userContainer]}>
      <View style={[styles.bubble, isAI ? styles.aiBubble : styles.userBubble]}>
        <Text style={styles.text}>{text}</Text>
      </View>
      {(isAI && onSpeak) && (
        <TouchableOpacity onPress={onSpeak} style={styles.speakButton}>
          <IconButton
            icon={isSpeaking ? 'pause-circle' : 'volume-high'}
            size={24}
            color={isAI ? '#4A90D9' : '#fff'}
          />
        </TouchableOpacity>
      )}
      {isListening && (
        <View style={styles.listeningIndicator}>
          <View style={styles.listeningDot} />
          <View style={[styles.listeningDot, styles.delay1]} />
          <View style={[styles.listeningDot, styles.delay2]} />
        </View>
      )}
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    flexDirection: 'row',
    marginVertical: 8,
    maxWidth: '85%',
  },
  aiContainer: {
    alignSelf: 'flex-start',
    flexDirection: 'row-reverse',
  },
  userContainer: {
    alignSelf: 'flex-end',
  },
  bubble: {
    padding: 16,
    borderRadius: 20,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.1,
    shadowRadius: 4,
  },
  aiBubble: {
    backgroundColor: '#F5F7FA',
    borderBottomLeftRadius: 8,
  },
  userBubble: {
    backgroundColor: '#4A90D9',
    borderBottomRightRadius: 8,
  },
  text: {
    fontSize: 16,
    lineHeight: 24,
    color: '#333',
  },
  userBubble: {
    backgroundColor: '#4A90D9',
  },
  userBubble: {
    backgroundColor: '#4A90D9',
    borderBottomRightRadius: 8,
  },
  text: {
    fontSize: 16,
    lineHeight: 24,
  },
  userBubble: {
    backgroundColor: '#4A90D9',
  },
  text: {
    fontSize: 16,
    lineHeight: 24,
  },
  userBubble: {
    backgroundColor: '#4A90D9',
  },
  text: {
    fontSize: 16,
    lineHeight: 24,
    color: '#fff',
  },
  speakButton: {
    marginLeft: 8,
    marginRight: -8,
  },
  listeningIndicator: {
    flexDirection: 'row',
    alignItems: 'center',
    marginLeft: 8,
    gap: 4,
  },
  listeningDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: '#4CAF50',
    animation: 'pulse 1s ease-in-out infinite',
  },
  delay1: {
    animationDelay: '0.2s',
  },
  delay2: {
    animationDelay: '0.4s',
  },
});
