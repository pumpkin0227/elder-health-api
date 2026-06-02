import React from 'react';
import { View, Text, StyleSheet } from 'react-native';
import { Card, Icon } from 'react-native-paper';
import { RISK_NAMES } from '../types/socratic';

interface RiskAlertCardProps {
  riskFlags: string[];
  summary?: string;
  recommendedAction?: string;
}

export const RiskAlertCard: React.FC<RiskAlertCardProps> = ({
  riskFlags,
  summary,
  recommendedAction,
}) => {
  const getRiskColor = (risk: string) => {
    switch (risk) {
      case 'emergency':
        return '#E53935';
      case 'fall_risk':
        return '#FF9800';
      case 'cognitive_risk':
        return '#1E88E5';
      case 'medication_risk':
        return '#7E57C2';
      default:
        return '#757575';
    }
  };

  const getRiskIcon = (risk: string) => {
    switch (risk) {
      case 'emergency':
        return 'alert-octagon';
      case 'fall_risk':
        return 'alert-triangle';
      case 'cognitive_risk':
        return 'brain';
      case 'medication_risk':
        return 'pill';
      default:
        return 'alert-circle';
    }
  };

  return (
    <Card style={styles.card}>
      <Card.Content>
        <View style={styles.header}>
          <Icon name="warning" size={24} color="#E53935" />
          <Text style={styles.title}>健康风险预警</Text>
        </View>
        
        <View style={styles.riskContainer}>
          {riskFlags.map((risk) => (
            <View
              key={risk}
              style={[styles.riskTag, { backgroundColor: getRiskColor(risk) }]}
            >
              <Icon name={getRiskIcon(risk)} size={16} color="#fff" />
              <Text style={styles.riskText}>{RISK_NAMES[risk] || risk}</Text>
            </View>
          ))}
        </View>

        {summary && (
          <View style={styles.section}>
            <Text style={styles.sectionTitle}>评估摘要</Text>
            <Text style={styles.sectionContent}>{summary}</Text>
          </View>
        )}

        {recommendedAction && (
          <View style={styles.section}>
            <Text style={styles.sectionTitle}>建议行动</Text>
            <Text style={styles.sectionContent}>{recommendedAction}</Text>
          </View>
        )}
      </Card.Content>
    </Card>
  );
};

const styles = StyleSheet.create({
  card: {
    margin: 16,
    elevation: 4,
    borderRadius: 12,
    borderLeftWidth: 4,
    borderLeftColor: '#E53935',
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: 16,
  },
  title: {
    fontSize: 18,
    fontWeight: 'bold',
    color: '#333',
  },
  riskContainer: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
    marginBottom: 16,
  },
  riskTag: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: 20,
  },
  riskText: {
    color: '#fff',
    fontSize: 14,
    fontWeight: '500',
  },
  section: {
    marginBottom: 12,
  },
  sectionTitle: {
    fontSize: 14,
    fontWeight: '600',
    color: '#666',
    marginBottom: 4,
  },
  sectionContent: {
    fontSize: 15,
    color: '#333',
    lineHeight: 22,
  },
});
