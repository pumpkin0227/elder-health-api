"""
苏格拉底健康问诊官 - 数据库管理
负责SQLite数据库的初始化、连接管理和表结构创建
"""
import sqlite3
import json
import os
from typing import Generator, Optional
from contextlib import contextmanager
from datetime import datetime
from dotenv import load_dotenv

# 加载环境变量
load_dotenv()

# 数据库配置
DATABASE_PATH = os.getenv("DATABASE_PATH", "health_assistant.db")


def get_db_path() -> str:
    """获取数据库文件路径"""
    if os.path.isabs(DATABASE_PATH):
        return DATABASE_PATH
    # 相对路径相对于backend目录
    backend_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    return os.path.join(backend_dir, DATABASE_PATH)


@contextmanager
def get_db_connection() -> Generator[sqlite3.Connection, None, None]:
    """
    数据库连接上下文管理器
    自动提交和关闭连接
    """
    conn = sqlite3.connect(get_db_path())
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def get_db_dependency():
    """
    FastAPI依赖注入用的数据库连接
    """
    conn = sqlite3.connect(get_db_path())
    conn.row_factory = sqlite3.Row
    try:
        yield conn
    finally:
        conn.close()


def init_database():
    """
    初始化数据库，创建所有需要的表
    """
    db_path = get_db_path()
    print(f"正在初始化数据库: {db_path}")
    
    with get_db_connection() as conn:
        c = conn.cursor()
        
        # 创建苏格拉底会话表
        c.execute('''
            CREATE TABLE IF NOT EXISTS socratic_sessions (
                session_id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                mode TEXT NOT NULL DEFAULT 'symptom_followup',
                original_question TEXT,
                symptom_type TEXT,
                risk_flags TEXT,  -- JSON数组
                summary TEXT,
                recommended_action TEXT,
                is_completed BOOLEAN DEFAULT 0,
                pushed_to_child BOOLEAN DEFAULT 0,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(user_id)
            )
        ''')
        
        # 创建问答记录表
        c.execute('''
            CREATE TABLE IF NOT EXISTS qa_pairs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                session_id TEXT NOT NULL,
                question TEXT NOT NULL,
                answer TEXT NOT NULL,
                question_order INTEGER NOT NULL,
                thinking_time REAL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (session_id) REFERENCES socratic_sessions(session_id)
            )
        ''')
        
        # 创建用户上下文表
        c.execute('''
            CREATE TABLE IF NOT EXISTS user_context (
                user_id TEXT PRIMARY KEY,
                diseases TEXT,  -- JSON数组
                medications TEXT,  -- JSON数组
                allergies TEXT,  -- JSON数组
                age INTEGER,
                gender TEXT,
                notes TEXT,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(user_id)
            )
        ''')
        
        # 创建风险规则表
        c.execute('''
            CREATE TABLE IF NOT EXISTS risk_rules (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                keyword TEXT NOT NULL,
                risk_type TEXT NOT NULL,
                severity TEXT DEFAULT 'medium',
                description TEXT,
                is_active BOOLEAN DEFAULT 1,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        ''')
        
        # 创建索引提高查询性能
        c.execute('CREATE INDEX IF NOT EXISTS idx_socratic_user_id ON socratic_sessions(user_id)')
        c.execute('CREATE INDEX IF NOT EXISTS idx_socratic_created ON socratic_sessions(created_at)')
        c.execute('CREATE INDEX IF NOT EXISTS idx_qa_session_id ON qa_pairs(session_id)')
        c.execute('CREATE INDEX IF NOT EXISTS idx_qa_order ON qa_pairs(session_id, question_order)')
        c.execute('CREATE INDEX IF NOT EXISTS idx_risk_keyword ON risk_rules(keyword)')
        c.execute('CREATE INDEX IF NOT EXISTS idx_risk_type ON risk_rules(risk_type)')
        
        # 初始化默认风险规则
        init_default_risk_rules(c)
        
        print("数据库初始化完成！")


def init_default_risk_rules(cursor: sqlite3.Cursor):
    """
    初始化默认的风险规则
    """
    # 检查是否已存在规则
    cursor.execute('SELECT COUNT(*) FROM risk_rules')
    count = cursor.fetchone()[0]
    if count > 0:
        print("风险规则已存在，跳过初始化")
        return
    
    # 默认风险规则
    default_rules = [
        # 跌倒风险
        ("头晕", "fall_risk", "medium", "老人主诉头晕，需要关注跌倒风险"),
        ("眩晕", "fall_risk", "medium", "老人主诉眩晕，需要关注跌倒风险"),
        ("腿软", "fall_risk", "medium", "老人主诉腿软，需要关注跌倒风险"),
        ("站不稳", "fall_risk", "high", "老人主诉站不稳，高跌倒风险"),
        ("摔倒", "fall_risk", "high", "老人摔倒过，高跌倒风险"),
        ("看不清", "fall_risk", "medium", "老人视力问题，跌倒风险"),
        
        # 认知下降风险
        ("不知道", "cognitive_risk", "medium", "老人回答不知道，可能存在认知问题"),
        ("忘记", "cognitive_risk", "medium", "老人忘记事情，需要关注认知状态"),
        ("记不清", "cognitive_risk", "medium", "老人记不清，可能存在认知问题"),
        
        # 药物副作用风险
        ("恶心", "medication_risk", "medium", "老人恶心，可能是药物副作用"),
        ("呕吐", "medication_risk", "medium", "老人呕吐，可能是药物副作用"),
        ("皮疹", "medication_risk", "medium", "老人皮疹，可能是药物副作用"),
        ("不舒服", "medication_risk", "low", "老人不舒服，需要关注用药情况"),
        
        # 紧急情况
        ("胸痛", "emergency", "high", "老人胸痛，紧急情况"),
        ("呼吸困难", "emergency", "high", "老人呼吸困难，紧急情况"),
        ("晕倒", "emergency", "high", "老人晕倒，紧急情况"),
        ("昏迷", "emergency", "high", "老人昏迷，紧急情况"),
        ("剧烈头痛", "emergency", "high", "老人剧烈头痛，紧急情况"),
    ]
    
    for keyword, risk_type, severity, description in default_rules:
        cursor.execute('''
            INSERT INTO risk_rules (keyword, risk_type, severity, description)
            VALUES (?, ?, ?, ?)
        ''', (keyword, risk_type, severity, description))
    
    print(f"已初始化 {len(default_rules)} 条风险规则")


def reset_database():
    """
    重置数据库（删除并重新创建）
    仅用于开发测试
    """
    db_path = get_db_path()
    if os.path.exists(db_path):
        os.remove(db_path)
        print(f"已删除数据库文件: {db_path}")
    init_database()


if __name__ == "__main__":
    init_database()
