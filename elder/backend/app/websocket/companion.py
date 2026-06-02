"""
虚拟共走伙伴 - WebSocket处理器
处理实时消息推送
"""
from fastapi import WebSocket
from typing import Dict, List
import json
from datetime import datetime


class CompanionConnectionManager:
    """虚拟共走伙伴连接管理器"""
    
    def __init__(self):
        self.active_connections: Dict[str, List[WebSocket]] = {
            "elder": {},
            "child": {}
        }
    
    async def connect(self, websocket: WebSocket, user_id: str, role: str = "elder"):
        """建立WebSocket连接"""
        await websocket.accept()
        
        if user_id not in self.active_connections.get(role, {}):
            self.active_connections[role][user_id] = []
        
        self.active_connections[role][user_id].append(websocket)
        print(f"[WebSocket] {role}用户 {user_id} 已连接")
    
    def disconnect(self, websocket: WebSocket, user_id: str, role: str = "elder"):
        """断开WebSocket连接"""
        if user_id in self.active_connections.get(role, {}):
            if websocket in self.active_connections[role][user_id]:
                self.active_connections[role][user_id].remove(websocket)
            
            if not self.active_connections[role][user_id]:
                del self.active_connections[role][user_id]
        
        print(f"[WebSocket] {role}用户 {user_id} 已断开")
    
    async def send_personal_message(self, message: dict, websocket: WebSocket):
        """发送个人消息"""
        try:
            await websocket.send_json(message)
        except Exception as e:
            print(f"[WebSocket] 发送消息失败: {e}")
    
    async def broadcast_to_role(self, message: dict, role: str, user_id: str = None):
        """向特定角色的用户广播消息"""
        connections = self.active_connections.get(role, {})
        
        if user_id:
            websockets = connections.get(user_id, [])
            for websocket in websockets:
                await self.send_personal_message(message, websocket)
        else:
            for user_id, websockets in connections.items():
                for websocket in websockets:
                    await self.send_personal_message(message, websocket)
    
    async def send_step_update(self, user_id: str, today_steps: int, 
                              total_steps: int, achieved: bool):
        """发送步数更新"""
        message = {
            "type": "step_update",
            "data": {
                "user_id": user_id,
                "today_steps": today_steps,
                "total_steps": total_steps,
                "achieved": achieved,
                "timestamp": datetime.now().isoformat()
            }
        }
        
        await self.broadcast_to_role(message, "elder", user_id)
    
    async def send_unlock_notification(self, elder_id: str, child_id: str,
                                     unlock_type: str, item_name: str):
        """发送解锁通知"""
        message = {
            "type": "unlock_notification",
            "data": {
                "elder_id": elder_id,
                "child_id": child_id,
                "unlock_type": unlock_type,
                "item_name": item_name,
                "message": f"解锁了【{item_name}】",
                "timestamp": datetime.now().isoformat()
            }
        }
        
        await self.broadcast_to_role(message, "child", child_id)
    
    async def send_milestone_notification(self, elder_id: str, child_id: str,
                                        total_steps: int):
        """发送里程碑通知"""
        message = {
            "type": "milestone_notification",
            "data": {
                "elder_id": elder_id,
                "child_id": child_id,
                "total_steps": total_steps,
                "message": f"累计走路{total_steps}步",
                "timestamp": datetime.now().isoformat()
            }
        }
        
        await self.broadcast_to_role(message, "child", child_id)


companion_connection_manager = CompanionConnectionManager()
