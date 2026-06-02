# 守望者 - 认知衰退预警与干预系统

## 项目简介

守望者是一个基于多模态AI的认知衰退预警与干预系统，专为银发族设计。系统实现无感监测、早期预警、可解释反馈，并连通子女端形成家庭守护闭环。

## 核心功能

### 老人端监测系统
- 后台自动步态采集（传感器/摄像头）
- 本地步态AI分析引擎
- 语音日记功能（转写、分析）
- 2D认知训练游戏（记忆配对、反应测试）
- AR步态骨骼可视化（演示用）

### 子女端守护系统
- 风险预警推送（含风险等级、具体指标、建议行动）
- 趋势报告展示（步态、认知能力等）
- 多老人绑定管理
- 可解释性分析结果查看

### 后端服务系统
- 特征数据存储与分析
- 风险评估规则引擎
- 微信小程序消息推送
- 模型更新与管理

## 技术栈

| 模块 | 技术栈 | 版本 |
|------|--------|------|
| 老人端App | Flutter | 3.41.7 |
| 子女端 | 微信小程序 | 原生 |
| 后端 | FastAPI + PostgreSQL + Redis | FastAPI 0.104.1 |
| 步态模型 | PyTorch → TFLite | PyTorch 2.1.0 |
| 语音分析 | Whisper.cpp + BERT | Whisper 1.0.0 |
| AR可视化 | MediaPipe Pose + Canvas | MediaPipe 0.10.14 |
| 2D游戏 | Flutter + Flame | Flame 1.8.0 |

## 项目结构

```
守望者/
├── specs/                  # 项目文档目录
├── elder-app/              # 老人端App（Flutter）
├── child-miniprogram/      # 子女端微信小程序
├── backend/                # 后端服务
├── models/                 # 模型相关
├── docs/                   # 文档目录
├── scripts/                # 脚本目录
├── .gitignore              # Git忽略文件
├── .env.example            # 环境变量示例
└── README.md               # 项目根说明
```

## 开发环境搭建

### 老人端（Flutter）
1. 安装 Flutter SDK 3.41.7
2. 安装 Android Studio 或 Xcode（根据目标平台）
3. 运行 `flutter pub get` 安装依赖
4. 运行 `flutter run` 启动应用

### 子女端（微信小程序）
1. 安装微信开发者工具
2. 导入 child-miniprogram 目录
3. 配置小程序 AppID
4. 运行预览

### 后端（FastAPI）
1. 安装 Python 3.9+
2. 运行 `pip install -r backend/requirements.txt` 安装依赖
3. 配置 .env 文件（基于 .env.example）
4. 运行 `uvicorn backend.main:app --reload` 启动服务

## 部署流程

### 老人端
- 构建 APK：`flutter build apk`
- 构建 iOS 包：`flutter build ios`

### 子女端
- 在微信开发者工具中提交审核
- 审核通过后发布

### 后端
- 容器化部署：使用 Docker
- 云服务部署：如 AWS、阿里云等

## 测试

### 单元测试
- 老人端：`flutter test`
- 后端：`pytest backend/tests/`

### 集成测试
- 端到端测试：使用 Flutter Driver 或 Cypress

## 安全考虑

- 数据加密：敏感数据加密存储
- API认证：使用JWT进行身份验证
- 权限控制：基于角色的访问控制
- 隐私保护：本地数据处理，最小化数据上传

## 项目文档

- 产品概述：`specs/产品概述.md`
- 技术栈选型：`specs/技术栈选型.md`
- 项目结构：`specs/项目结构.md`
- API文档：`docs/api/`
- 设计文档：`docs/design/`
- 用户指南：`docs/user_guide/`

## 团队协作

- 版本控制：Git
- 分支管理：主分支、开发分支、功能分支
- 代码规范：遵循各技术栈的最佳实践

## 许可证

本项目采用 MIT 许可证。

## 联系我们

如有问题或建议，请联系项目团队。
