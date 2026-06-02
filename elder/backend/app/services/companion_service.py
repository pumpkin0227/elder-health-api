"""
虚拟共走伙伴 - 业务逻辑服务层
处理业务规则和逻辑
"""
from typing import List, Dict, Any, Optional, Tuple
from datetime import datetime
import uuid
from app.dao.companion_dao import CompanionDAO
from app.models_companion import CharacterConfig, SceneConfig


class CompanionService:
    """虚拟共走伙伴服务"""
    
    def __init__(self):
        self.dao = CompanionDAO()
    
    def get_user_status(self, user_id: str) -> Dict[str, Any]:
        """获取用户状态"""
        user = self.dao.get_or_create_user(user_id)
        today_record = self.dao.get_today_record(user_id)
        today_steps = today_record.steps if today_record else 0
        unlocked_chars = self.dao.get_unlocked_characters(user_id)
        unlocked_scenes = self.dao.get_unlocked_scenes(user_id)
        
        characters = self.dao.get_all_characters()
        current_char = next((c for c in characters if c.character_id == user.current_character), None)
        
        scenes = self.dao.get_all_scenes()
        current_scene = next((s for s in scenes if s.scene_id == user.current_scene), None)
        
        progress = (today_steps / user.daily_goal * 100) if user.daily_goal > 0 else 0
        achieved = today_steps >= user.daily_goal
        
        return {
            "user_id": user_id,
            "current_character": user.current_character,
            "current_character_name": current_char.name if current_char else "",
            "current_character_emoji": current_char.emoji if current_char else "",
            "current_scene": user.current_scene,
            "current_scene_name": current_scene.name if current_scene else "",
            "today_steps": today_steps,
            "total_steps": user.total_steps,
            "daily_goal": user.daily_goal,
            "progress": round(progress, 1),
            "achieved": achieved,
            "consecutive_days": user.consecutive_days,
            "unlocked_characters": unlocked_chars,
            "unlocked_scenes": unlocked_scenes
        }
    
    def update_steps(self, user_id: str, steps: int) -> Tuple[bool, int, int, bool, List[str]]:
        """更新步数，返回(成功, 今日步数, 累计步数, 达标, 新解锁列表)"""
        user = self.dao.get_or_create_user(user_id)
        today_steps, total_steps = self.dao.update_user_steps(user_id, steps)
        
        achieved = today_steps >= user.daily_goal
        new_unlocks = []
        
        if achieved:
            new_unlocks = self.dao.check_and_create_unlocks(user_id, total_steps)
        
        return True, today_steps, total_steps, achieved, new_unlocks
    
    def manual_record(self, user_id: str, steps: int, 
                     duration: int = 0, character: str = "duck",
                     scene: str = "living-room") -> Tuple[bool, int, int, bool, List[str]]:
        """手动记录步数"""
        self.dao.get_or_create_user(user_id)
        
        success, today_steps, total_steps, achieved, new_unlocks = self.update_steps(user_id, steps)
        
        return success, today_steps, total_steps, achieved, new_unlocks
    
    def get_characters(self, user_id: str) -> Dict[str, Any]:
        """获取角色列表"""
        user = self.dao.get_or_create_user(user_id)
        characters = self.dao.get_all_characters()
        unlocked_ids = self.dao.get_unlocked_characters(user_id)
        
        character_list = []
        for char in characters:
            unlocked = char.character_id in unlocked_ids
            unlocked_at = None
            
            if unlocked and char.unlock_steps > 0:
                unlocked_at = datetime.now().isoformat()
            
            character_list.append({
                "character_id": char.character_id,
                "name": char.name,
                "emoji": char.emoji,
                "unlock_steps": char.unlock_steps,
                "effect": char.effect,
                "description": char.description,
                "unlocked": unlocked,
                "unlocked_at": unlocked_at
            })
        
        return {
            "total_steps": user.total_steps,
            "characters": character_list
        }
    
    def select_character(self, user_id: str, character_id: str) -> Tuple[bool, str]:
        """选择角色"""
        unlocked_ids = self.dao.get_unlocked_characters(user_id)
        
        if character_id not in unlocked_ids:
            return False, "该角色尚未解锁"
        
        success = self.dao.set_user_character(user_id, character_id)
        
        if success:
            return True, character_id
        return False, "选择角色失败"
    
    def get_scenes(self, user_id: str) -> List[Dict[str, Any]]:
        """获取场景列表"""
        scenes = self.dao.get_all_scenes()
        unlocked_ids = self.dao.get_unlocked_scenes(user_id)
        
        scene_list = []
        for scene in scenes:
            scene_list.append({
                "scene_id": scene.scene_id,
                "name": scene.name,
                "css_class": scene.css_class,
                "unlock_steps": scene.unlock_steps,
                "description": scene.description,
                "unlocked": scene.scene_id in unlocked_ids
            })
        
        return scene_list
    
    def select_scene(self, user_id: str, scene_id: str) -> Tuple[bool, str]:
        """选择场景"""
        unlocked_ids = self.dao.get_unlocked_scenes(user_id)
        
        if scene_id not in unlocked_ids:
            return False, "该场景尚未解锁"
        
        success = self.dao.set_user_scene(user_id, scene_id)
        
        if success:
            return True, scene_id
        return False, "选择场景失败"
    
    def set_daily_goal(self, user_id: str, goal: int) -> Tuple[bool, int]:
        """设置每日目标"""
        self.dao.get_or_create_user(user_id)
        success = self.dao.set_daily_goal(user_id, goal)
        
        if success:
            return True, goal
        return False, 0
    
    def get_weekly_stats(self, user_id: str) -> Dict[str, Any]:
        """获取周统计数据"""
        return self.dao.get_weekly_stats(user_id)
    
    def create_unlock_notification(self, elder_id: str, child_id: str,
                                  unlock_type: str, item_id: str, 
                                  item_name: str, total_steps: int) -> int:
        """创建解锁通知"""
        if unlock_type == "character":
            message = f"您的老人解锁了【{item_name}】作为共走伙伴"
        elif unlock_type == "scene":
            message = f"您的老人解锁了【{item_name}】场景"
        else:
            message = f"您的老人达到了{total_steps}步里程碑"
        
        notification_id = self.dao.create_notification(
            elder_id, child_id, unlock_type, item_name, message
        )
        
        self.dao.create_unlock_record(elder_id, unlock_type, item_id, total_steps)
        
        return notification_id
    
    def sync_data(self, user_id: str, today_steps: int, total_steps: int,
                 current_character: str, current_scene: str) -> Dict[str, Any]:
        """同步数据"""
        self.dao.get_or_create_user(user_id)
        
        sync_id = str(uuid.uuid4())
        
        self.dao.update_user_steps(user_id, today_steps)
        
        return {
            "success": True,
            "sync_id": sync_id,
            "synced_at": datetime.now().isoformat()
        }
    
    def get_child_today(self, child_id: str, elder_id: str) -> Optional[Dict[str, Any]]:
        """获取子女端今日数据"""
        user = self.dao.get_or_create_user(elder_id)
        today_record = self.dao.get_today_record(elder_id)
        today_steps = today_record.steps if today_record else 0
        
        characters = self.dao.get_all_characters()
        current_char = next((c for c in characters if c.character_id == user.current_character), None)
        
        scenes = self.dao.get_all_scenes()
        current_scene = next((s for s in scenes if s.scene_id == user.current_scene), None)
        
        progress = (today_steps / user.daily_goal * 100) if user.daily_goal > 0 else 0
        achieved = today_steps >= user.daily_goal
        
        return {
            "elder_name": "老人",
            "date": datetime.now().strftime('%Y-%m-%d'),
            "today_steps": today_steps,
            "daily_goal": user.daily_goal,
            "progress": round(progress, 1),
            "current_character": {
                "id": user.current_character,
                "name": current_char.name if current_char else "",
                "emoji": current_char.emoji if current_char else ""
            },
            "current_scene": {
                "id": user.current_scene,
                "name": current_scene.name if current_scene else ""
            },
            "achieved": achieved
        }
    
    def get_child_notifications(self, child_id: str, limit: int = 10,
                               offset: int = 0) -> Dict[str, Any]:
        """获取子女端通知列表"""
        total, notifications = self.dao.get_notifications(child_id, limit, offset)
        
        return {
            "total": total,
            "notifications": notifications
        }
    
    def mark_notification_read(self, notification_id: int) -> bool:
        """标记通知已读"""
        return self.dao.mark_notification_read(notification_id)
    
    def send_encouragement(self, user_id: str, message: str) -> bool:
        """子女给老人发送鼓励消息"""
        return self.dao.add_encouragement(user_id, message)
    
    def get_encouragements(self, user_id: str) -> List[Dict[str, Any]]:
        """老人获取未读的鼓励消息"""
        return self.dao.get_encouragements(user_id)
    
    def get_unlocks(self, user_id: str) -> List[Dict[str, Any]]:
        """获取已解锁的角色"""
        return self.dao.get_unlocked_characters_detail(user_id)
    
    def record_unlock(self, user_id: str, character_id: str, unlock_steps: int) -> bool:
        """记录角色解锁"""
        return self.dao.add_unlock_record(user_id, character_id, unlock_steps)
