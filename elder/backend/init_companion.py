"""
虚拟共走伙伴数据库初始化脚本
"""
import sqlite3
import os

# 获取数据库路径
DATABASE_PATH = "health_assistant.db"

def init_companion_tables():
    """初始化虚拟共走伙伴相关的数据库表"""
    conn = sqlite3.connect(DATABASE_PATH)
    c = conn.cursor()
    
    print("正在创建虚拟共走伙伴数据库表...")
    
    # 1. 虚拟共走用户状态表
    c.execute('''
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
        )
    ''')
    
    # 2. 步行记录表
    c.execute('''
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
        )
    ''')
    
    # 3. 角色配置表
    c.execute('''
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
        )
    ''')
    
    # 4. 场景配置表
    c.execute('''
        CREATE TABLE IF NOT EXISTS scene_configs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            scene_id TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            css_class TEXT NOT NULL,
            unlock_steps INTEGER NOT NULL,
            description TEXT,
            is_active BOOLEAN DEFAULT 1,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # 5. 解锁记录表
    c.execute('''
        CREATE TABLE IF NOT EXISTS unlock_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            unlock_type TEXT NOT NULL CHECK(unlock_type IN ('character', 'scene')),
            item_id TEXT NOT NULL,
            total_steps INTEGER NOT NULL,
            unlocked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            notified INTEGER DEFAULT 0
        )
    ''')
    
    # 6. 解锁通知表
    c.execute('''
        CREATE TABLE IF NOT EXISTS companion_notifications (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            elder_id TEXT NOT NULL,
            child_id TEXT NOT NULL,
            notification_type TEXT NOT NULL CHECK(notification_type IN ('character', 'scene', 'milestone')),
            item_name TEXT,
            message TEXT NOT NULL,
            read INTEGER DEFAULT 0,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # 7. 同步队列表
    c.execute('''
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
        )
    ''')
    
    # 创建索引
    c.execute('CREATE INDEX IF NOT EXISTS idx_companion_user ON companion_users(user_id)')
    c.execute('CREATE INDEX IF NOT EXISTS idx_walk_records_user_date ON walk_records(user_id, record_date)')
    c.execute('CREATE INDEX IF NOT EXISTS idx_unlock_user ON unlock_records(user_id)')
    c.execute('CREATE INDEX IF NOT EXISTS idx_unlock_type ON unlock_records(unlock_type)')
    
    # 插入角色配置
    c.execute('SELECT COUNT(*) FROM character_configs')
    if c.fetchone()[0] == 0:
        c.execute('''
            INSERT INTO character_configs (character_id, name, emoji, unlock_steps, effect, description)
            VALUES (?, ?, ?, ?, ?, ?)
        ''', ('duck', '小黄鸭', '🦆', 0, '无', '默认角色'))
        c.execute('''
            INSERT INTO character_configs (character_id, name, emoji, unlock_steps, effect, description)
            VALUES (?, ?, ?, ?, ?, ?)
        ''', ('panda', '熊猫', '🐼', 5000, '竹叶飘落', '累计5000步解锁'))
        c.execute('''
            INSERT INTO character_configs (character_id, name, emoji, unlock_steps, effect, description)
            VALUES (?, ?, ?, ?, ?, ?)
        ''', ('dog', '狗狗', '🐕', 10000, '摇尾巴', '累计10000步解锁'))
        print("已插入角色配置")
    
    # 插入场景配置
    c.execute('SELECT COUNT(*) FROM scene_configs')
    if c.fetchone()[0] == 0:
        c.execute('''
            INSERT INTO scene_configs (scene_id, name, css_class, unlock_steps, description)
            VALUES (?, ?, ?, ?, ?)
        ''', ('living-room', '客厅', 'living-room', 0, '温馨的客厅'))
        c.execute('''
            INSERT INTO scene_configs (scene_id, name, css_class, unlock_steps, description)
            VALUES (?, ?, ?, ?, ?)
        ''', ('park', '公园', 'park', 2000, '阳光公园'))
        c.execute('''
            INSERT INTO scene_configs (scene_id, name, css_class, unlock_steps, description)
            VALUES (?, ?, ?, ?, ?)
        ''', ('riverside', '河边', 'riverside', 6000, '宁静河边'))
        c.execute('''
            INSERT INTO scene_configs (scene_id, name, css_class, unlock_steps, description)
            VALUES (?, ?, ?, ?, ?)
        ''', ('bamboo', '竹林', 'bamboo', 12000, '清幽竹林'))
        print("已插入场景配置")
    
    conn.commit()
    conn.close()
    print("虚拟共走伙伴数据库初始化完成！")

if __name__ == "__main__":
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    init_companion_tables()
