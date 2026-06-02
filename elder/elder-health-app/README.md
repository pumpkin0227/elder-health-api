# 苏格拉底健康问诊助手 - React Native 客户端

基于 React Native + Expo 构建的老年健康问诊应用，支持语音交互和智能健康评估。

## 🚀 功能特性

- **症状问诊**：AI 通过追问收集健康信息
- **快速筛查**：每日定时健康检查
- **语音交互**：支持语音输入输出（STT/TTS）
- **风险预警**：自动识别跌倒、认知、药物风险
- **评估报告**：生成结构化健康摘要

## 📋 技术栈

- **框架**：React Native 0.74 + Expo 51
- **UI**：React Native Paper
- **导航**：React Navigation
- **语音**：expo-speech + expo-speech-recognition
- **网络**：Axios

## 📁 项目结构

```
elder-health-app/
├── src/
│   ├── components/          # UI 组件
│   │   ├── VoiceChatBubble.tsx    # 语音聊天气泡
│   │   └── RiskAlertCard.tsx      # 风险预警卡片
│   ├── pages/               # 页面组件
│   │   ├── HomePage.tsx          # 首页
│   │   └── ConversationPage.tsx  # 问诊会话页
│   ├── services/            # 服务层
│   │   ├── socraticService.ts    # 问诊 API 服务
│   │   └── voiceService.ts       # 语音服务
│   └── types/               # TypeScript 类型定义
│       └── socratic.ts           # 数据模型
├── App.tsx                  # 主应用入口
├── index.js                 # Expo 入口
├── package.json             # 依赖配置
├── app.json                 # Expo 配置
└── tsconfig.json            # TypeScript 配置
```

## 🚀 快速开始

### 前置条件

- Node.js >= 18.x
- Expo CLI >= 6.x
- 后端服务运行在 http://localhost:8000

### 安装依赖

```bash
cd elder-health-app
npm install
```

### 启动开发服务器

```bash
npm start
```

### 运行在设备上

```bash
# iOS
npm run ios

# Android
npm run android

# Web
npm run web
```

## 🔧 配置

后端 API 地址在 `src/services/socraticService.ts` 中配置：

```typescript
const BASE_URL = 'http://localhost:8000';
```

## 📱 功能说明

### 首页功能
1. **症状问诊**：描述症状，AI 会追问收集信息
2. **快速筛查**：日常健康检查，约 4-5 个问题
3. **语音助手**：播放欢迎语

### 问诊流程
1. 输入或语音描述症状
2. AI 逐轮提问（最多 5 轮）
3. 自动识别风险并标记
4. 生成评估摘要和建议
5. 推送给子女端

## 🌐 后端 API

确保后端服务已启动：
- 地址：http://localhost:8000
- API 文档：http://localhost:8000/docs

## 📝 注意事项

1. **麦克风权限**：首次使用需要授予麦克风权限
2. **网络连接**：确保设备能访问后端服务
3. **语音质量**：建议在安静环境下使用语音功能

## 📄 许可证

MIT License
