from fastapi import FastAPI, HTTPException, Depends, WebSocket
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any
import sqlite3
import json
import uuid
from datetime import datetime
import os
from dotenv import load_dotenv

# 导入我们的模块
from app.database import init_database, get_db_dependency
from app.api.socratic import router as socratic_router
from app.api.companion import router as companion_router, child_router as companion_child_router
from app.api.werun import router as werun_router
from app.api.websocket import connection_manager
from app.websocket.companion import companion_connection_manager
from app.scheduler import init_scheduler, shutdown_scheduler
from app.services.werun_service import init_werun_service

load_dotenv()

app = FastAPI(title="健康助手智能服务", version="1.3")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 初始化数据库（包括苏格拉底问诊表）
init_database()

# 注册路由
app.include_router(socratic_router, prefix="/api/socratic", tags=["苏格拉底问诊"])
app.include_router(companion_router, prefix="/api/companion", tags=["虚拟共走伙伴"])
app.include_router(companion_child_router, prefix="/api/child/companion", tags=["子女端-虚拟共走伙伴"])
app.include_router(werun_router, prefix="/api/werun", tags=["微信运动"])

# 健康检查端点
@app.get("/health")
def health_check():
    return {"status": "healthy", "version": "1.3"}

# WebSocket 端点 - 测试
@app.websocket("/ws/test/{user_id}")
async def websocket_test_endpoint(websocket: WebSocket, user_id: str):
    """测试 WebSocket 连接"""
    await websocket.accept()
    print(f"测试连接成功: {user_id}")
    try:
        while True:
            data = await websocket.receive_text()
            print(f"收到: {data}")
            await websocket.send_text(f"收到: {data}")
    except Exception as e:
        print(f"连接异常: {e}")

# WebSocket 端点 - 用户端
@app.websocket("/ws/user/{user_id}")
async def websocket_user_endpoint(websocket: WebSocket, user_id: str):
    """用户端 WebSocket 连接"""
    await connection_manager.connect(websocket, user_id, role="user")
    try:
        while True:
            data = await websocket.receive_text()
            print(f"收到来自用户 {user_id} 的消息: {data}")
    except Exception as e:
        print(f"用户 {user_id} 连接异常: {e}")
    finally:
        connection_manager.disconnect(user_id, role="user")

# WebSocket 端点 - 虚拟共走老人端
@app.websocket("/ws/companion/elder/{user_id}")
async def websocket_companion_elder(websocket: WebSocket, user_id: str):
    """虚拟共走老人端 WebSocket 连接"""
    await companion_connection_manager.connect(websocket, user_id, role="elder")
    try:
        while True:
            data = await websocket.receive_text()
            print(f"收到来自虚拟共走老人 {user_id} 的消息: {data}")
    except Exception as e:
        print(f"虚拟共走老人 {user_id} 连接异常: {e}")
    finally:
        companion_connection_manager.disconnect(websocket, user_id, role="elder")

# WebSocket 端点 - 虚拟共走子女端
@app.websocket("/ws/companion/child/{child_id}")
async def websocket_companion_child(websocket: WebSocket, child_id: str):
    """虚拟共走子女端 WebSocket 连接"""
    await companion_connection_manager.connect(websocket, child_id, role="child")
    try:
        while True:
            data = await websocket.receive_text()
            print(f"收到来自虚拟共走子女端 {child_id} 的消息: {data}")
    except Exception as e:
        print(f"虚拟共走子女端 {child_id} 连接异常: {e}")
    finally:
        companion_connection_manager.disconnect(websocket, child_id, role="child")

# WebSocket 端点 - 子女端
@app.websocket("/ws/child/{parent_user_id}")
async def websocket_child_endpoint(websocket: WebSocket, parent_user_id: str):
    """子女端 WebSocket 连接（用于接收预警通知）"""
    await connection_manager.connect(websocket, parent_user_id, role="child")
    try:
        while True:
            data = await websocket.receive_text()
            print(f"收到来自子女端 {parent_user_id} 的消息: {data}")
    except Exception as e:
        print(f"子女端 {parent_user_id} 连接异常: {e}")
    finally:
        connection_manager.disconnect(parent_user_id, role="child")

# 应用启动和关闭事件
@app.on_event("startup")
async def startup_event():
    """应用启动时执行"""
    # 初始化微信运动服务
    wx_appid = os.getenv("WX_APPID", "")
    wx_secret = os.getenv("WX_SECRET", "")
    if wx_appid and wx_secret:
        init_werun_service(wx_appid, wx_secret)
        print("[STARTUP] 微信运动服务初始化成功")
    else:
        print("[STARTUP] 微信运动服务未配置（缺少 WX_APPID 或 WX_SECRET）")
    
    # 启动定时调度器
    init_scheduler()
    print("[STARTUP] 应用启动完成")

@app.on_event("shutdown")
async def shutdown_event():
    """应用关闭时执行"""
    shutdown_scheduler()
    print("[SHUTDOWN] 应用关闭")

# 保持原有代码的兼容性 - 重新定义旧的get_db
def get_db():
    conn = sqlite3.connect("health_assistant.db")
    conn.row_factory = sqlite3.Row
    try:
        yield conn
    finally:
        conn.close()

# 保持原有的旧表初始化函数，防止旧功能出错
def init_old_tables():
    conn = sqlite3.connect("health_assistant.db")
    c = conn.cursor()
    
    c.execute('''
        CREATE TABLE IF NOT EXISTS users (
            user_id TEXT PRIMARY KEY,
            name TEXT,
            age INTEGER,
            gender TEXT,
            diseases TEXT,
            medications TEXT,
            emergency_contact TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    c.execute('''
        CREATE TABLE IF NOT EXISTS health_records (
            record_id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT,
            record_type TEXT,
            value REAL,
            unit TEXT,
            recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(user_id)
        )
    ''')
    
    c.execute('''
        CREATE TABLE IF NOT EXISTS conversations (
            conversation_id TEXT PRIMARY KEY,
            user_id TEXT,
            history TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(user_id)
        )
    ''')
    
    c.execute('''
        CREATE TABLE IF NOT EXISTS feedback (
            feedback_id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT,
            conversation_id TEXT,
            question TEXT,
            answer TEXT,
            helpful BOOLEAN,
            comment TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    conn.commit()
    conn.close()

# 兼容旧代码
try:
    from deepseek_api import DeepSeekClient
    DEEPSEEK_API_KEY = os.getenv("DEEPSEEK_API_KEY", "sk-956a0f6f8e6e45039fbf28fdf2454c42")
    deepseek_client = DeepSeekClient(DEEPSEEK_API_KEY)
except:
    print("DeepSeek API 客户端初始化失败，旧功能可能不可用")
    deepseek_client = None

class UserProfile(BaseModel):
    user_id: Optional[str] = None
    name: Optional[str] = None
    age: Optional[int] = None
    gender: Optional[str] = None
    diseases: Optional[List[str]] = []
    medications: Optional[List[str]] = []
    emergency_contact: Optional[str] = None

class HealthRecord(BaseModel):
    record_type: str
    value: float
    unit: str

class ChatMessage(BaseModel):
    role: str
    content: str

class ChatRequest(BaseModel):
    user_id: str
    message: str
    conversation_id: Optional[str] = None

class ChatResponse(BaseModel):
    conversation_id: str
    answer: str
    intent: str
    entities: Dict[str, Any]
    confidence: float
    sources: List[str]
    warning_level: Optional[str] = None
    next_question: Optional[str] = None

class FeedbackRequest(BaseModel):
    user_id: str
    conversation_id: str
    question: str
    answer: str
    helpful: bool
    comment: Optional[str] = None

@app.post("/api/users", response_model=UserProfile)
def create_user(profile: UserProfile, db: sqlite3.Connection = Depends(get_db)):
    user_id = profile.user_id or str(uuid.uuid4())
    diseases_json = json.dumps(profile.diseases or [])
    medications_json = json.dumps(profile.medications or [])
    
    c = db.cursor()
    c.execute('''
        INSERT OR REPLACE INTO users 
        (user_id, name, age, gender, diseases, medications, emergency_contact, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
    ''', (user_id, profile.name, profile.age, profile.gender, diseases_json, medications_json, profile.emergency_contact))
    db.commit()
    
    return UserProfile(
        user_id=user_id,
        name=profile.name,
        age=profile.age,
        gender=profile.gender,
        diseases=profile.diseases,
        medications=profile.medications,
        emergency_contact=profile.emergency_contact
    )

@app.get("/api/users/{user_id}", response_model=UserProfile)
def get_user(user_id: str, db: sqlite3.Connection = Depends(get_db)):
    c = db.cursor()
    c.execute('SELECT * FROM users WHERE user_id = ?', (user_id,))
    row = c.fetchone()
    
    if not row:
        raise HTTPException(status_code=404, detail="用户不存在")
    
    return UserProfile(
        user_id=row['user_id'],
        name=row['name'],
        age=row['age'],
        gender=row['gender'],
        diseases=json.loads(row['diseases'] or '[]'),
        medications=json.loads(row['medications'] or '[]'),
        emergency_contact=row['emergency_contact']
    )

@app.post("/api/users/{user_id}/health-records")
def add_health_record(user_id: str, record: HealthRecord, db: sqlite3.Connection = Depends(get_db)):
    c = db.cursor()
    c.execute('INSERT INTO health_records (user_id, record_type, value, unit) VALUES (?, ?, ?, ?)',
              (user_id, record.record_type, record.value, record.unit))
    db.commit()
    return {"message": "记录添加成功"}

@app.get("/api/users/{user_id}/health-records")
def get_health_records(user_id: str, record_type: Optional[str] = None, db: sqlite3.Connection = Depends(get_db)):
    c = db.cursor()
    if record_type:
        c.execute('SELECT * FROM health_records WHERE user_id = ? AND record_type = ? ORDER BY recorded_at DESC',
                  (user_id, record_type))
    else:
        c.execute('SELECT * FROM health_records WHERE user_id = ? ORDER BY recorded_at DESC', (user_id,))
    rows = c.fetchall()
    
    return [{
        "record_id": row['record_id'],
        "record_type": row['record_type'],
        "value": row['value'],
        "unit": row['unit'],
        "recorded_at": row['recorded_at']
    } for row in rows]

@app.post("/api/chat", response_model=ChatResponse)
def chat(request: ChatRequest, db: sqlite3.Connection = Depends(get_db)):
    user_id = request.user_id
    message = request.message
    conversation_id = request.conversation_id or str(uuid.uuid4())
    
    c = db.cursor()
    c.execute('SELECT * FROM users WHERE user_id = ?', (user_id,))
    user_row = c.fetchone()
    
    user_profile = None
    if user_row:
        user_profile = {
            "name": user_row['name'],
            "age": user_row['age'],
            "gender": user_row['gender'],
            "diseases": json.loads(user_row['diseases'] or '[]'),
            "medications": json.loads(user_row['medications'] or '[]'),
            "emergency_contact": user_row['emergency_contact']
        }
    
    c.execute('SELECT history FROM conversations WHERE conversation_id = ?', (conversation_id,))
    history_row = c.fetchone()
    conversation_history = json.loads(history_row['history']) if history_row else []
    
    response = deepseek_client.chat_with_context(
        message=message,
        history=conversation_history,
        user_profile=user_profile
    )
    
    conversation_history.append({"role": "user", "content": message})
    conversation_history.append({"role": "assistant", "content": response['answer']})
    
    if len(conversation_history) > 20:
        conversation_history = conversation_history[-20:]
    
    c.execute('''
        INSERT OR REPLACE INTO conversations
        (conversation_id, user_id, history, updated_at)
        VALUES (?, ?, ?, CURRENT_TIMESTAMP)
    ''', (conversation_id, user_id, json.dumps(conversation_history)))
    db.commit()
    
    return ChatResponse(
        conversation_id=conversation_id,
        answer=response['answer'],
        intent=response.get('intent', 'general'),
        entities=response.get('entities', {}),
        confidence=response.get('confidence', 0.8),
        sources=response.get('sources', []),
        warning_level=response.get('warning_level'),
        next_question=response.get('next_question')
    )

@app.post("/api/feedback")
def submit_feedback(feedback: FeedbackRequest, db: sqlite3.Connection = Depends(get_db)):
    c = db.cursor()
    c.execute('''
        INSERT INTO feedback 
        (user_id, conversation_id, question, answer, helpful, comment)
        VALUES (?, ?, ?, ?, ?, ?)
    ''', (feedback.user_id, feedback.conversation_id, feedback.question, feedback.answer, feedback.helpful, feedback.comment))
    db.commit()
    return {"message": "反馈提交成功"}

@app.get("/api/health")
def health_check():
    return {"status": "healthy", "service": "health_assistant"}

if __name__ == "__main__":
    import uvicorn
    port = int(os.getenv("API_PORT", 8000))
    uvicorn.run(app, host="0.0.0.0", port=port)