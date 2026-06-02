-- ============================================
-- 虚拟共走伙伴 数据库迁移脚本
-- 版本: 1.0
-- 创建日期: 2026-05-30
-- 说明: 为虚拟共走伙伴功能创建所需的数据表
-- ============================================

-- 1. 虚拟共走用户状态表
CREATE TABLE IF NOT EXISTS companion_users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL UNIQUE,
    current_character TEXT DEFAULT 'duck',
    current_scene TEXT DEFAULT 'living-room',
    total_steps INTEGER DEFAULT 0,
    daily_goal INTEGER DEFAULT 3000,
    consecutive_days INTEGER DEFAULT 0,
    last_record_date TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. 步行记录表
CREATE TABLE IF NOT EXISTS walk_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL,
    record_date TEXT NOT NULL,
    steps INTEGER DEFAULT 0,
    duration INTEGER DEFAULT 0,
    character_used TEXT DEFAULT 'duck',
    scene_used TEXT DEFAULT 'living-room',
    goal INTEGER DEFAULT 3000,
    achieved BOOLEAN DEFAULT 0,
    synced INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, record_date)
);

-- 3. 角色配置表
CREATE TABLE IF NOT EXISTS character_configs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    character_id TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    emoji TEXT NOT NULL,
    unlock_steps INTEGER NOT NULL,
    effect TEXT,
    description TEXT,
    is_active BOOLEAN DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. 场景配置表
CREATE TABLE IF NOT EXISTS scene_configs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    scene_id TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    css_class TEXT NOT NULL,
    unlock_steps INTEGER NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 5. 解锁记录表
CREATE TABLE IF NOT EXISTS unlock_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL,
    unlock_type TEXT NOT NULL CHECK(unlock_type IN ('character', 'scene')),
    item_id TEXT NOT NULL,
    total_steps INTEGER NOT NULL,
    unlocked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notified INTEGER DEFAULT 0
);

-- 6. 解锁通知表
CREATE TABLE IF NOT EXISTS companion_notifications (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    elder_id TEXT NOT NULL,
    child_id TEXT NOT NULL,
    notification_type TEXT NOT NULL CHECK(notification_type IN ('character', 'scene', 'milestone')),
    item_name TEXT,
    message TEXT NOT NULL,
    read INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 7. 同步队列表（用于离线场景）
CREATE TABLE IF NOT EXISTS companion_sync_queue (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL,
    data_type TEXT NOT NULL,
    data TEXT NOT NULL,
    status TEXT DEFAULT 'pending' CHECK(status IN ('pending', 'syncing', 'completed', 'failed')),
    retry_count INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_attempt TIMESTAMP,
    error_message TEXT
);

-- ============================================
-- 索引创建
-- ============================================

CREATE INDEX IF NOT EXISTS idx_companion_user ON companion_users(user_id);
CREATE INDEX IF NOT EXISTS idx_walk_records_user_date ON walk_records(user_id, record_date);
CREATE INDEX IF NOT EXISTS idx_unlock_user ON unlock_records(user_id);
CREATE INDEX IF NOT EXISTS idx_unlock_type ON unlock_records(unlock_type);
CREATE INDEX IF NOT EXISTS idx_notif_elder ON companion_notifications(elder_id);
CREATE INDEX IF NOT EXISTS idx_notif_child ON companion_notifications(child_id);
CREATE INDEX IF NOT EXISTS idx_notif_read ON companion_notifications(read);
CREATE INDEX IF NOT EXISTS idx_sync_status ON companion_sync_queue(status);

-- ============================================
-- 初始化配置数据
-- ============================================

-- 插入角色配置
INSERT OR IGNORE INTO character_configs (character_id, name, emoji, unlock_steps, effect, description) VALUES
('duck', '小黄鸭', '🦆', 0, '无', '默认角色，简单可爱，适合初学者'),
('panda', '熊猫', '🐼', 5000, '竹叶飘落特效', '累计5000步解锁，可爱的大熊猫，有竹叶特效'),
('dog', '狗狗', '🐕', 10000, '摇尾巴动画', '累计10000步解锁，忠诚的狗狗，会摇尾巴');

-- 插入场景配置
INSERT OR IGNORE INTO scene_configs (scene_id, name, css_class, unlock_steps, description) VALUES
('living-room', '客厅', 'living-room', 0, '温馨的客厅场景'),
('park', '公园', 'park', 2000, '阳光明媚的公园，累计2000步解锁'),
('riverside', '河边', 'riverside', 6000, '宁静的河边，累计6000步解锁'),
('bamboo', '竹林', 'bamboo', 12000, '清幽的竹林，累计12000步解锁');

-- ============================================
-- 初始化现有老人的虚拟共走记录
-- ============================================

INSERT OR IGNORE INTO companion_users (user_id, current_character, current_scene, total_steps, daily_goal)
SELECT user_id, 'duck', 'living-room', 0, 3000
FROM users WHERE user_type = 'elder' OR user_id LIKE 'elder_%';

-- ============================================
-- 验证查询
-- ============================================

-- 查看所有表
SELECT name FROM sqlite_master WHERE type='table';

-- 查看角色配置
SELECT * FROM character_configs;

-- 查看场景配置
SELECT * FROM scene_configs;

-- 查看用户状态
SELECT * FROM companion_users LIMIT 5;

-- ============================================
-- 回滚脚本（如果需要）
-- ============================================

-- DROP TABLE IF EXISTS companion_sync_queue;
-- DROP TABLE IF EXISTS companion_notifications;
-- DROP TABLE IF EXISTS unlock_records;
-- DROP TABLE IF EXISTS scene_configs;
-- DROP TABLE IF EXISTS character_configs;
-- DROP TABLE IF EXISTS walk_records;
-- DROP TABLE IF EXISTS companion_users;

PRINT '虚拟共走伙伴数据库迁移完成！';
