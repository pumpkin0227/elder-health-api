# 虚拟共走伙伴 API 接口文档

## 1. 接口概述

### 基础信息
- **Base URL**: `http://localhost:8000/api`
- **协议**: HTTP RESTful
- **数据格式**: JSON
- **字符编码**: UTF-8

### 通用请求头
```
Content-Type: application/json
```

### 通用响应格式
```json
{
    "code": 0,
    "message": "success",
    "data": {}
}
```

## 2. 老人端接口

### 2.1 同步步数数据

**接口**: `POST /companion/sync`

**描述**: 同步老人端的步数数据到后端

**请求体**:
```json
{
    "user_id": "elder_001",
    "today_steps": 1500,
    "total_steps": 6500,
    "current_character": "duck",
    "current_scene": "park",
    "timestamp": 1704067200000
}
```

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "sync_id": "sync_abc123",
        "synced_at": "2026-05-30T10:30:00Z"
    }
}
```

**错误码**:
- `40001`: 参数错误
- `40002`: 用户不存在
- `50001`: 服务器内部错误

---

### 2.2 获取角色解锁状态

**接口**: `GET /companion/characters`

**描述**: 获取老人的角色解锁状态

**查询参数**:
| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| user_id | string | 是 | 老人用户ID |

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "total_steps": 6500,
        "unlocked_characters": ["duck"],
        "characters": [
            {
                "id": "duck",
                "name": "小黄鸭",
                "emoji": "🦆",
                "unlock_steps": 0,
                "unlocked": true,
                "unlocked_at": null
            },
            {
                "id": "panda",
                "name": "熊猫",
                "emoji": "🐼",
                "unlock_steps": 5000,
                "unlocked": true,
                "unlocked_at": "2026-05-28T14:30:00Z"
            },
            {
                "id": "dog",
                "name": "狗狗",
                "emoji": "🐕",
                "unlock_steps": 10000,
                "unlocked": false,
                "unlocked_at": null
            }
        ]
    }
}
```

---

### 2.3 获取场景解锁状态

**接口**: `GET /companion/scenes`

**描述**: 获取老人的场景解锁状态

**查询参数**:
| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| user_id | string | 是 | 老人用户ID |

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "unlocked_scenes": ["living-room", "park"],
        "scenes": [
            {
                "id": "living-room",
                "name": "客厅",
                "unlock_steps": 0,
                "unlocked": true
            },
            {
                "id": "park",
                "name": "公园",
                "unlock_steps": 2000,
                "unlocked": true
            },
            {
                "id": "riverside",
                "name": "河边",
                "unlock_steps": 6000,
                "unlocked": false
            },
            {
                "id": "bamboo",
                "name": "竹林",
                "unlock_steps": 12000,
                "unlocked": false
            }
        ]
    }
}
```

---

### 2.4 获取本周步数趋势

**接口**: `GET /companion/weekly`

**描述**: 获取老人本周的步数趋势数据

**查询参数**:
| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| user_id | string | 是 | 老人用户ID |

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "week_start": "2026-05-24",
        "week_end": "2026-05-30",
        "daily_goal": 3000,
        "daily_steps": [
            { "date": "2026-05-24", "day": "周一", "steps": 3200, "achieved": true },
            { "date": "2026-05-25", "day": "周二", "steps": 2800, "achieved": false },
            { "date": "2026-05-26", "day": "周三", "steps": 3500, "achieved": true },
            { "date": "2026-05-27", "day": "周四", "steps": 4100, "achieved": true },
            { "date": "2026-05-28", "day": "周五", "steps": 2900, "achieved": false },
            { "date": "2026-05-29", "day": "周六", "steps": 3800, "achieved": true },
            { "date": "2026-05-30", "day": "周日", "steps": 1500, "achieved": false }
        ],
        "summary": {
            "total_steps": 21800,
            "avg_steps": 3114,
            "achieved_days": 4,
            "total_days": 7
        }
    }
}
```

---

### 2.5 解锁通知

**接口**: `POST /companion/unlock`

**描述**: 当老人解锁新角色/场景时通知后端，推送消息给子女端

**请求体**:
```json
{
    "user_id": "elder_001",
    "type": "character",
    "item_id": "panda",
    "total_steps": 5000,
    "timestamp": 1704067200000
}
```

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "notification_id": "notif_xyz789",
        "pushed_to": ["child_001", "child_002"]
    }
}
```

## 3. 子女端接口

### 3.1 获取今日合走数据

**接口**: `GET /child/companion/today`

**描述**: 获取老人今日的合走数据

**查询参数**:
| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| child_id | string | 是 | 子女用户ID |
| elder_id | string | 是 | 老人用户ID |

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "elder_name": "王奶奶",
        "date": "2026-05-30",
        "today_steps": 1500,
        "daily_goal": 3000,
        "progress": 50,
        "current_character": {
            "id": "duck",
            "name": "小黄鸭",
            "emoji": "🦆"
        },
        "current_scene": {
            "id": "park",
            "name": "公园"
        },
        "achieved": false
    }
}
```

---

### 3.2 获取本周步数趋势

**接口**: `GET /child/companion/weekly`

**描述**: 获取老人本周的步数趋势

**查询参数**:
| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| child_id | string | 是 | 子女用户ID |
| elder_id | string | 是 | 老人用户ID |

**响应**: 同老人端 `/companion/weekly` 接口

---

### 3.3 获取解锁通知列表

**接口**: `GET /child/companion/notifications`

**描述**: 获取老人解锁新角色的通知列表

**查询参数**:
| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| child_id | string | 是 | 子女用户ID |
| elder_id | string | 是 | 老人用户ID |
| limit | int | 否 | 返回数量，默认10 |
| offset | int | 否 | 偏移量，默认0 |

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": {
        "total": 3,
        "notifications": [
            {
                "id": "notif_001",
                "elder_name": "王奶奶",
                "type": "character",
                "item_name": "熊猫",
                "message": "王奶奶解锁了【熊猫】作为共走伙伴",
                "created_at": "2026-05-28T14:30:00Z",
                "read": false
            },
            {
                "id": "notif_002",
                "elder_name": "王奶奶",
                "type": "scene",
                "item_name": "公园",
                "message": "王奶奶解锁了【公园】场景",
                "created_at": "2026-05-27T10:15:00Z",
                "read": true
            }
        ]
    }
}
```

---

### 3.4 标记通知已读

**接口**: `PUT /child/companion/notifications/{id}/read`

**描述**: 标记某条通知为已读

**路径参数**:
| 参数 | 类型 | 说明 |
|------|------|------|
| id | string | 通知ID |

**响应**:
```json
{
    "code": 0,
    "message": "success",
    "data": null
}
```

## 4. WebSocket 接口

### 4.1 实时步数推送

**连接地址**: `ws://localhost:8000/ws/companion/{user_id}`

**描述**: 建立WebSocket连接，实时接收步数更新

**服务端推送消息格式**:
```json
{
    "type": "step_update",
    "data": {
        "user_id": "elder_001",
        "today_steps": 1500,
        "total_steps": 6500,
        "achieved": false
    }
}
```

### 4.2 解锁通知推送

**服务端推送消息格式**:
```json
{
    "type": "unlock_notification",
    "data": {
        "elder_name": "王奶奶",
        "elder_id": "elder_001",
        "type": "character",
        "item_name": "熊猫",
        "message": "王奶奶解锁了【熊猫】作为共走伙伴"
    }
}
```

## 5. 错误码说明

| 错误码 | 说明 | 处理建议 |
|--------|------|----------|
| 0 | 成功 | - |
| 40001 | 参数错误 | 检查请求参数是否完整且格式正确 |
| 40002 | 用户不存在 | 确认用户ID是否正确 |
| 40003 | 权限不足 | 确认用户关系是否正确绑定 |
| 40101 | 未登录 | 请先登录 |
| 50001 | 服务器内部错误 | 重试或联系技术支持 |
| 50002 | 数据库连接失败 | 检查服务器状态 |

## 6. 数据模型

### 6.1 CompanionRecord（合走记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | string | 记录ID |
| user_id | string | 老人用户ID |
| date | date | 日期 |
| today_steps | int | 今日步数 |
| total_steps | int | 累计步数 |
| current_character | string | 当前角色ID |
| current_scene | string | 当前场景ID |
| daily_goal | int | 今日目标 |
| created_at | datetime | 创建时间 |
| updated_at | datetime | 更新时间 |

### 6.2 UnlockRecord（解锁记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | string | 记录ID |
| user_id | string | 老人用户ID |
| type | string | 解锁类型（character/scene） |
| item_id | string | 解锁项ID |
| unlocked_at | datetime | 解锁时间 |

### 6.3 Notification（通知）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | string | 通知ID |
| elder_id | string | 老人用户ID |
| child_id | string | 子女用户ID |
| type | string | 通知类型 |
| item_name | string | 解锁项名称 |
| message | string | 通知消息 |
| read | bool | 是否已读 |
| created_at | datetime | 创建时间 |

---

**文档版本**: 1.0
**创建日期**: 2026-05-30
**最后更新**: 2026-05-30
