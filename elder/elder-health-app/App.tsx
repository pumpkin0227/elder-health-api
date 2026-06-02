import React from 'react';
import { NavigationContainer } from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { Provider as PaperProvider } from 'react-native-paper';
import { HomePage } from './src/pages/HomePage';
import { ConversationPage } from './src/pages/ConversationPage';

const Stack = createNativeStackNavigator();

const App: React.FC = () => {
  return (
    <PaperProvider>
      <NavigationContainer>
        <Stack.Navigator
          initialRouteName="Home"
          screenOptions={{
            headerStyle: {
              backgroundColor: '#fff',
            },
            headerTitleStyle: {
              fontWeight: 'bold',
            },
          }}
        >
          <Stack.Screen
            name="Home"
            options={{ title: '健康问诊助手' }}
          >
            {(props) => (
              <HomePage
                onStartSymptomFollowup={(question) => {
                  props.navigation.navigate('Conversation', {
                    question,
                    mode: 'symptom_followup',
                  });
                }}
                onStartQuickScreening={() => {
                  props.navigation.navigate('Conversation', {
                    question: '每日健康筛查',
                    mode: 'quick_screening',
                  });
                }}
              />
            )}
          </Stack.Screen>
          <Stack.Screen
            name="Conversation"
            options={{ title: '问诊中' }}
            component={ConversationPage}
          />
        </Stack.Navigator>
      </NavigationContainer>
    </PaperProvider>
  );
};

export default App;
