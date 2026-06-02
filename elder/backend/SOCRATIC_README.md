# 苏格拉底健康问诊官 - 完整使用说明

## 📋 功能概览

### 核心功能
- **症状追问模式**：老人描述症状后，AI 生成追问问题，收集完整信息
- **快速筛查模式**：定时触发（如每天上午10点），AI 主动询问健康状况
- **风险自动标记**：自动检测跌倒、认知下降、药物副作用等风险
- **智能摘要生成**：问诊结束后生成结构化报告
- **子女端推送**：发现风险时自动推送给子女

### 技术栈
- **后端**：FastAPI + SQLite + APScheduler
- **前端**：Flutter（语音识别 + 语音合成）
- **推送**：企业微信机器人、自定义 Webhook

---

## 🚀 快速开始

### 1. 安装依赖
```bash
cd backend
pip install -r requirements.txt
```

### 2. 配置环境变量
```bash
cp .env.example .env
# 编辑 .env 文件，填入配置
```

### 3. 启动后端服务
```bash
python -m uvicorn app:app --reload --host 0.0.0.0 --port 8000
```

### 4. 访问 API 文档
打开浏览器访问：`http://localhost:8000/docs`

---

## 📁 项目结构

```
backend/
├── app.py                          # 主应用入口
├── requirements.txt                # Python 依赖
├── .env.example                   # 环境变量示例
├── SOCRATIC_README.md             # 本文档
└── app/
    ├── database.py                # 数据库管理
    ├── models.py                  # 数据模型
    ├── dao.py                     # 数据访问层
    ├── scheduler.py               # 定时任务调度器 ⭐ 新增
    ├── api/
    │   └── socratic.py            # 问诊 API
    ├── schemas/
    │   └── socratic.py            # API 数据结构
    └── services/
        ├── socratic_interviewer.py  # 苏格拉底问诊器
        ├── screening_generator.py   # 筛查问题生成
        ├── risk_engine.py          # 风险标记引擎
        ├── summary_generator.py    # 摘要生成
        └── push_service.py         # 推送服务 ⭐ 新增
```

---

## 🔧 配置说明

### 环境变量配置 (.env)

```env
# DeepSeek API 配置
DEEPSEEK_API_KEY=sk-xxxx

# 数据库配置
DATABASE_PATH=health_assistant.db

# 定时任务配置
SCREENING_HOUR=10          # 快速筛查执行小时（24小时制）
SCREENING_MINUTE=0         # 快速筛查执行分钟

# 推送服务配置
PUSH_ENABLED=false
# 企业微信机器人 webhook
ENTERPRISE_WECHAT_WEBHOOK=https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=your-key
# 自定义 webhook 推送地址
CUSTOM_WEBHOOK_URL=https://your-server.com/webhook

# 服务器配置
HOST=0.0.0.0
PORT=8000
```

---

## 📡 API 接口文档

### 1. 开始问诊会话
`POST /api/socratic/start`

请求示例：
```json
{
  "user_id": "elder_001",
  "original_question": "我最近有点头晕",
  "mode": "symptom_followup"
}
```

响应示例：
```json
{
  "session_id": "uuid-string",
  "first_question": "是感觉天旋地转，还是头重脚轻？",
  "symptom_type": "dizziness"
}
```

### 2. 提交回答
`POST /api/socratic/answer`

请求示例：
```json
{
  "session_id": "uuid-string",
  "answer": "天旋地转",
  "thinking_time": 3.5
}
```

响应示例：
```json
{
  "next_question": "转头或者翻身的时候会加重吗？",
  "is_completed": false,
  "risk_flags": ["fall_risk"],
  "needs_push": false
}
```

完成时的响应：
```json
{
  "next_question": null,
  "is_completed": true,
  "risk_flags": ["fall_risk"],
  "summary": "问诊摘要...",
  "recommended_action": "建议就医...",
  "needs_push": true
}
```

### 3. 获取会话详情
`GET /api/socratic/session/{session_id}`

### 4. 获取用户会话历史
`GET /api/socratic/user/{user_id}/sessions`

### 5. 更新用户上下文
`POST /api/socratic/user-context`

请求示例：
```json
{
  "user_id": "elder_001",
  "diseases": ["高血压", "糖尿病"],
  "medications": ["二甲双胍", "降压药"],
  "age": 75,
  "gender": "男"
}
```

### 6. 标记会话已推送
`POST /api/socratic/mark-pushed`

---

## ⏰ 定时任务说明

### 快速筛查定时任务
- 默认每天上午 10:00 执行
- 可通过环境变量 `SCREENING_HOUR` 和 `SCREENING_MINUTE` 配置
- 任务会：
  1. 获取所有配置了用户上下文的老人
  2. 为每位老人生成快速筛查问题
  3. 记录会话数据
  4. 检测到风险时自动推送

### 定时任务管理
定时任务通过 APScheduler 实现，在应用启动时自动初始化：

```python
from app.scheduler import screening_scheduler

# 添加自定义任务
screening_scheduler.add_user_screening("elder_001", hour=9, minute=30)

# 移除任务
screening_scheduler.remove_user_screening("elder_001")
```

---

## 📱 推送服务说明

### 支持的推送方式

#### 1. 企业微信机器人推送
配置环境变量：
```env
PUSH_ENABLED=true
ENTERPRISE_WECHAT_WEBHOOK=https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=your-key
```

推送消息格式（Markdown）：
```markdown
## ⚠️ 健康预警

**时间**: 2024-01-15 10:30:00

**内容**: 快速筛查发现风险：跌倒风险。建议及时关注。

**风险类型**: 跌倒风险
**会话ID**: uuid-string
**摘要**: 问诊摘要...
```

#### 2. 自定义 Webhook 推送
配置环境变量：
```env
PUSH_ENABLED=true
CUSTOM_WEBHOOK_URL=https://your-server.com/webhook
```

Webhook 接收数据格式：
```json
{
  "user_id": "elder_001",
  "title": "⚠️ 健康预警 - 跌倒风险",
  "content": "问诊内容...",
  "extra": {
    "session_id": "uuid-string",
    "risk_flags": ["fall_risk"],
    "summary": "问诊摘要...",
    "recommended_action": "建议就医..."
  },
  "timestamp": "2024-01-15T10:30:00.000000"
}
```

---

## 🎯 风险类型说明

| 风险类型 | 中文名称 | 严重程度 | 说明 |
|---------|---------|---------|------|
| `fall_risk` | 跌倒风险 | 高 | 主诉头晕、腿软、站不稳等 |
| `cognitive_risk` | 认知下降风险 | 中 | 回答迟疑、忘记事情等 |
| `medication_risk` | 药物副作用风险 | 中 | 主诉恶心、皮疹等 |
| `emergency` | 紧急情况 | 紧急 | 胸痛、呼吸困难、晕倒等 |

---

## 🩺 症状类型说明

| 症状类型 | 中文名称 |
|---------|---------|
| `headache` | 头痛 |
| `dizziness` | 头晕 |
| `foot_numbness` | 脚麻 |
| `chest_pain` | 胸痛 |
| `joint_pain` | 关节痛 |
| `back_pain` | 背痛 |
| `general` | 一般症状 |

---

## 📊 数据库表结构

### 1. socratic_sessions（问诊会话表）
| 字段 | 类型 | 说明 |
|-----|------|------|
| session_id | TEXT | 会话ID（主键） |
| user_id | TEXT | 用户ID |
| mode | TEXT | 模式：symptom_followup 或 screening |
| original_question | TEXT | 原始问题 |
| symptom_type | TEXT | 症状类型 |
| risk_flags | TEXT | 风险标记（JSON数组） |
| summary | TEXT | 摘要 |
| recommended_action | TEXT | 建议行动 |
| is_completed | BOOLEAN | 是否完成 |
| pushed_to_child | BOOLEAN | 是否推送给子女 |
| created_at | TIMESTAMP | 创建时间 |
| updated_at | TIMESTAMP | 更新时间 |

### 2. qa_pairs（问答记录表）
| 字段 | 类型 | 说明 |
|-----|------|------|
| id | INTEGER | 自增ID（主键） |
| session_id | TEXT | 会话ID（外键） |
| question | TEXT | 问题 |
| answer | TEXT | 回答 |
| question_order | INTEGER | 问题序号 |
| thinking_time | REAL | 思考时间（秒） |
| created_at | TIMESTAMP | 创建时间 |

### 3. user_context（用户上下文表）
| 字段 | 类型 | 说明 |
|-----|------|------|
| user_id | TEXT | 用户ID（主键） |
| diseases | TEXT | 疾病（JSON数组） |
| medications | TEXT | 用药（JSON数组） |
| allergies | TEXT | 过敏（JSON数组） |
| age | INTEGER | 年龄 |
| gender | TEXT | 性别 |
| notes | TEXT | 备注 |
| updated_at | TIMESTAMP | 更新时间 |

---

## 🧪 测试示例

### 1. 快速测试流程（使用 curl）

#### 步骤1：创建用户上下文
```bash
curl -X POST http://localhost:8000/api/socratic/user-context \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "test_elder",
    "diseases": ["高血压", "糖尿病"],
    "medications": ["二甲双胍"],
    "age": 75,
    "gender": "男"
  }'
```

#### 步骤2：开始问诊
```bash
curl -X POST http://localhost:8000/api/socratic/start \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "test_elder",
    "original_question": "我最近有点头晕",
    "mode": "symptom_followup"
  }'
```

#### 步骤3：提交回答（需要先获取 session_id）
```bash
curl -X POST http://localhost:8000/api/socratic/answer \
  -H "Content-Type: application/json" \
  -d '{
    "session_id": "your-session-id",
    "answer": "天旋地转的感觉",
    "thinking_time": 2.5
  }'
```

---

## 🔍 常见问题

### Q: 如何配置推送服务？
A: 在 `.env` 文件中设置：
```env
PUSH_ENABLED=true
ENTERPRISE_WECHAT_WEBHOOK=your-webhook-url
```

### Q: 定时任务没有执行？
A: 检查：
1. `.env` 文件中的时间配置是否正确
2. 应用是否正常启动
3. 查看控制台日志是否有错误

### Q: 如何手动触发快速筛查？
A: 可以通过 API 调用，或者直接使用 Python：
```python
from app.scheduler import screening_scheduler
screening_scheduler._run_daily_screening()
```

---

## 📞 技术支持

如有问题，请查看：
- FastAPI 文档：`http://localhost:8000/docs`
- 前端集成说明：`../elder-app/FLUTTER_INTEGRATION.md`
- 任务规划文档：`../specs/features/苏格拉底健康问诊官_任务规划.md`
