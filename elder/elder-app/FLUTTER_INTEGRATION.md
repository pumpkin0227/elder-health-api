# 苏格拉底健康问诊官 - Flutter 集成说明

## 📱 已创建的文件

### 1. 数据模型
- [lib/models/socratic_models.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/models/socratic_models.dart)
  - `SocraticSession` - 会话数据模型
  - `QAPair` - 问答对数据模型
  - `UserContext` - 用户上下文模型
  - `StartSessionResponse` - 开始会话响应
  - `AnswerResponse` - 回答响应
  - `ScreeningQuestionsResponse` - 筛查问题响应
  - `SessionDetailResponse` - 会话详情响应

### 2. 服务层
- [lib/services/socratic_service.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/services/socratic_service.dart)
  - 调用后端 API
  - 管理会话生命周期
  - 处理错误和异常

- [lib/services/voice_service.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/services/voice_service.dart)
  - 语音识别（speech_to_text）
  - 语音合成（flutter_tts）
  - 状态管理

### 3. UI组件
- [lib/widgets/voice_chat_bubble.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/widgets/voice_chat_bubble.dart)
  - `VoiceChatBubble` - 语音聊天气泡
  - `VoiceInputButton` - 语音输入按钮

- [lib/widgets/risk_alert_card.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/widgets/risk_alert_card.dart)
  - `RiskAlertCard` - 风险预警卡片
  - `RiskAlertList` - 预警列表

### 4. 页面
- [lib/pages/health_assistant/symptom_followup_page.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/pages/health_assistant/symptom_followup_page.dart)
  - 症状追问模式页面
  - AI智能追问
  - 语音交互

- [lib/pages/health_assistant/quick_screening_page.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/pages/health_assistant/quick_screening_page.dart)
  - 每日快速筛查页面
  - 定时触发
  - 进度显示

- [lib/pages/health_assistant/child_alert_page.dart](file:///d:/我和美璐/elderly-people/elder/elder-app/lib/pages/health_assistant/child_alert_page.dart)
  - 子女端预警查看页面
  - 历史记录
  - 详细问答查看

## 🚀 快速开始

### 1. 启动后端服务

```bash
cd backend
python -m uvicorn app:app --reload --host 0.0.0.0 --port 8000
```

### 2. Flutter 页面使用示例

#### 症状问诊模式

```dart
import 'package:flutter/material.dart';
import 'pages/health_assistant/symptom_followup_page.dart';

Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => SymptomFollowupPage(
      userId: 'elder_001',
      initialQuestion: '我最近有点头晕',
    ),
  ),
);
```

#### 快速筛查模式

```dart
import 'package:flutter/material.dart';
import 'pages/health_assistant/quick_screening_page.dart';

Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => QuickScreeningPage(
      userId: 'elder_001',
      isScheduled: true, // 是否为定时触发
    ),
  ),
);
```

#### 子女端预警页面

```dart
import 'package:flutter/material.dart';
import 'pages/health_assistant/child_alert_page.dart';

Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => ChildAlertPage(
      childUserId: 'child_001',
      elderId: 'elder_001',
    ),
  ),
);
```

## 📋 功能说明

### 症状追问模式

1. **启动问诊**：用户描述症状，AI自动识别症状类型
2. **智能追问**：AI根据症状类型，生成5个追问问题
3. **语音交互**：支持全程语音输入输出
4. **风险检测**：实时检测回答中的风险关键词
5. **自动摘要**：追问完成后自动生成结构化摘要

### 快速筛查模式

1. **个性化问题**：根据用户病史和用药生成问题
2. **每日定时**：可设置每日固定时间触发
3. **进度显示**：显示当前问题和总体进度
4. **风险累积**：检测连续异常情况

### 子女端预警

1. **实时推送**：检测到风险时自动推送给子女
2. **风险卡片**：清晰展示风险类型和严重程度
3. **一键操作**：联系老人、建议就医
4. **详细查看**：查看完整的问答记录

## 🔧 配置说明

### 后端API地址

默认配置在 `lib/services/socratic_service.dart`：

```dart
static const String baseUrl = 'http://10.0.2.2:8000';
```

对于真机测试，需要修改为实际服务器地址：

```dart
static const String baseUrl = 'http://YOUR_SERVER_IP:8000';
```

### 语音设置

在 `lib/services/voice_service.dart` 中可以调整：

```dart
await _flutterTts.setLanguage('zh-CN');
await _flutterTts.setSpeechRate(0.5);  // 语速 0.0-1.0
await _flutterTts.setVolume(1.0);     // 音量 0.0-1.0
await _flutterTts.setPitch(1.0);      // 音调 0.5-2.0
```

## 📊 风险类型

| 风险类型 | 说明 | 严重程度 |
|---------|------|---------|
| fall_risk | 跌倒风险 | 高 |
| cognitive_risk | 认知下降风险 | 中 |
| medication_risk | 药物副作用风险 | 中 |
| emergency | 紧急情况 | 紧急 |

## 🎯 症状类型

| 症状类型 | 中文说明 |
|---------|---------|
| headache | 头痛 |
| dizziness | 头晕 |
| foot_numbness | 脚麻 |
| chest_pain | 胸痛 |
| joint_pain | 关节痛 |
| back_pain | 背痛 |
| general | 一般症状 |

## 📝 注意事项

1. **权限要求**：语音功能需要麦克风权限
2. **网络要求**：需要连接到后端服务
3. **语音识别**：建议在安静环境下使用
4. **老年友好**：界面设计考虑老年人使用习惯

## 🔄 后续开发建议

1. **定时任务**：使用 Flutter Background Service 实现定时筛查
2. **推送通知**：集成极光/个推等推送服务
3. **离线缓存**：使用 SharedPreferences 缓存用户上下文
4. **数据分析**：记录历史数据，分析健康趋势

## 📞 技术支持

如有问题，请查看：
- [后端API文档](file:///d:/我和美璐/elderly-people/elder/backend/SOCRATIC_README.md)
- [任务规划文档](file:///d:/我和美璐/elderly-people/elder/specs/features/苏格拉底健康问诊官_任务规划.md)
