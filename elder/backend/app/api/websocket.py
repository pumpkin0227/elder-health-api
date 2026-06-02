"""
苏格拉底健康问诊官 - WebSocket 连接管理
支持实时推送通知给子女端
"""
from typing import Dict, List
from fastapi import WebSocket, WebSocketDisconnect


class ConnectionManager:
    """WebSocket 连接管理器"""
    
    def __init__(self):
        # 存储活跃连接: {user_id: WebSocket}
        self.active_connections: Dict[str, WebSocket] = {}
        # 存储子女端连接: {parent_user_id: WebSocket}
        self.child_connections: Dict[str, WebSocket] = {}
    
    async def connect(self, websocket: WebSocket, user_id: str, role: str = "user"):
        """建立连接"""
        await websocket.accept()
        if role == "child":
            self.child_connections[user_id] = websocket
        else:
            self.active_connections[user_id] = websocket
        print(f"✅ WebSocket 连接成功: {user_id} ({role})")
    
    def disconnect(self, user_id: str, role: str = "user"):
        """断开连接"""
        if role == "child":
            self.child_connections.pop(user_id, None)
        else:
            self.active_connections.pop(user_id, None)
        print(f"❌ WebSocket 断开: {user_id} ({role})")
    
    async def send_to_child(self, parent_user_id: str, message: dict):
        """向子女端发送消息"""
        if parent_user_id in self.child_connections:
            try:
                await self.child_connections[parent_user_id].send_json(message)
                return True
            except Exception as e:
                print(f"发送消息失败: {e}")
                self.disconnect(parent_user_id, "child")
        return False
    
    async def send_to_user(self, user_id: str, message: dict):
        """向用户端发送消息"""
        if user_id in self.active_connections:
            try:
                await self.active_connections[user_id].send_json(message)
                return True
            except Exception as e:
                print(f"发送消息失败: {e}")
                self.disconnect(user_id)
        return False
    
    async def broadcast(self, message: dict):
        """向所有连接广播消息"""
        # 广播给用户端
        for user_id, connection in self.active_connections.items():
            try:
                await connection.send_json(message)
            except Exception as e:
                print(f"广播给用户 {user_id} 失败: {e}")
                self.disconnect(user_id)
        
        # 广播给子女端
        for user_id, connection in self.child_connections.items():
            try:
                await connection.send_json(message)
            except Exception as e:
                print(f"广播给子女 {user_id} 失败: {e}")
                self.disconnect(user_id, "child")
    
    def get_active_users(self) -> List[str]:
        """获取活跃用户列表"""
        return list(self.active_connections.keys())
    
    def get_active_children(self) -> List[str]:
        """获取活跃子女端列表"""
        return list(self.child_connections.keys())


# 全局连接管理器
connection_manager = ConnectionManager()
