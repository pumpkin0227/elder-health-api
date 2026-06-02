"""
虚拟共走伙伴 - 数据模型
定义虚拟共走伙伴功能的数据结构
"""
from dataclasses import dataclass, field
from typing import List, Optional, Dict, Any
from datetime import datetime, date
from enum import Enum


class UnlockType(str, Enum):
    """解锁类型枚举"""
    CHARACTER = "character"
    SCENE = "scene"


class NotificationType(str, Enum):
    """通知类型枚举"""
    CHARACTER = "character"
    SCENE = "scene"
    MILESTONE = "milestone"


class SyncStatus(str, Enum):
    """同步状态枚举"""
    PENDING = "pending"
    SYNCING = "syncing"
    COMPLETED = "completed"
    FAILED = "failed"


@dataclass
class CharacterConfig:
    """角色配置数据模型"""
    character_id: str
    name: str
    emoji: str
    unlock_steps: int
    effect: Optional[str] = None
    description: Optional[str] = None
    is_active: bool = True
    created_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "character_id": self.character_id,
            "name": self.name,
            "emoji": self.emoji,
            "unlock_steps": self.unlock_steps,
            "effect": self.effect,
            "description": self.description,
            "is_active": self.is_active,
            "created_at": self.created_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "CharacterConfig":
        """从字典创建对象"""
        return cls(
            character_id=data.get("character_id", ""),
            name=data.get("name", ""),
            emoji=data.get("emoji", ""),
            unlock_steps=data.get("unlock_steps", 0),
            effect=data.get("effect"),
            description=data.get("description"),
            is_active=data.get("is_active", True),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now()
        )


@dataclass
class SceneConfig:
    """场景配置数据模型"""
    scene_id: str
    name: str
    css_class: str
    unlock_steps: int
    description: Optional[str] = None
    is_active: bool = True
    created_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "scene_id": self.scene_id,
            "name": self.name,
            "css_class": self.css_class,
            "unlock_steps": self.unlock_steps,
            "description": self.description,
            "is_active": self.is_active,
            "created_at": self.created_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "SceneConfig":
        """从字典创建对象"""
        return cls(
            scene_id=data.get("scene_id", ""),
            name=data.get("name", ""),
            css_class=data.get("css_class", ""),
            unlock_steps=data.get("unlock_steps", 0),
            description=data.get("description"),
            is_active=data.get("is_active", True),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now()
        )


@dataclass
class CompanionUser:
    """虚拟共走用户状态数据模型"""
    user_id: str
    current_character: str = "duck"
    current_scene: str = "living-room"
    total_steps: int = 0
    daily_goal: int = 3000
    consecutive_days: int = 0
    last_record_date: Optional[str] = None
    created_at: datetime = field(default_factory=datetime.now)
    updated_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "user_id": self.user_id,
            "current_character": self.current_character,
            "current_scene": self.current_scene,
            "total_steps": self.total_steps,
            "daily_goal": self.daily_goal,
            "consecutive_days": self.consecutive_days,
            "last_record_date": self.last_record_date,
            "created_at": self.created_at.isoformat(),
            "updated_at": self.updated_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "CompanionUser":
        """从字典创建对象"""
        return cls(
            user_id=data.get("user_id", ""),
            current_character=data.get("current_character", "duck"),
            current_scene=data.get("current_scene", "living-room"),
            total_steps=data.get("total_steps", 0),
            daily_goal=data.get("daily_goal", 3000),
            consecutive_days=data.get("consecutive_days", 0),
            last_record_date=data.get("last_record_date"),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now(),
            updated_at=datetime.fromisoformat(data["updated_at"]) if data.get("updated_at") else datetime.now()
        )


@dataclass
class WalkRecord:
    """步行记录数据模型"""
    user_id: str
    record_date: str
    steps: int = 0
    duration: int = 0
    character_used: str = "duck"
    scene_used: str = "living-room"
    goal: int = 3000
    achieved: bool = False
    synced: bool = False
    id: Optional[int] = None
    created_at: datetime = field(default_factory=datetime.now)
    updated_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "id": self.id,
            "user_id": self.user_id,
            "record_date": self.record_date,
            "steps": self.steps,
            "duration": self.duration,
            "character_used": self.character_used,
            "scene_used": self.scene_used,
            "goal": self.goal,
            "achieved": self.achieved,
            "synced": self.synced,
            "created_at": self.created_at.isoformat(),
            "updated_at": self.updated_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "WalkRecord":
        """从字典创建对象"""
        return cls(
            id=data.get("id"),
            user_id=data.get("user_id", ""),
            record_date=data.get("record_date", ""),
            steps=data.get("steps", 0),
            duration=data.get("duration", 0),
            character_used=data.get("character_used", "duck"),
            scene_used=data.get("scene_used", "living-room"),
            goal=data.get("goal", 3000),
            achieved=data.get("achieved", False),
            synced=data.get("synced", False),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now(),
            updated_at=datetime.fromisoformat(data["updated_at"]) if data.get("updated_at") else datetime.now()
        )


@dataclass
class UnlockRecord:
    """解锁记录数据模型"""
    user_id: str
    unlock_type: str
    item_id: str
    total_steps: int
    id: Optional[int] = None
    unlocked_at: datetime = field(default_factory=datetime.now)
    notified: bool = False
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "id": self.id,
            "user_id": self.user_id,
            "unlock_type": self.unlock_type,
            "item_id": self.item_id,
            "total_steps": self.total_steps,
            "unlocked_at": self.unlocked_at.isoformat(),
            "notified": self.notified
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "UnlockRecord":
        """从字典创建对象"""
        return cls(
            id=data.get("id"),
            user_id=data.get("user_id", ""),
            unlock_type=data.get("unlock_type", ""),
            item_id=data.get("item_id", ""),
            total_steps=data.get("total_steps", 0),
            unlocked_at=datetime.fromisoformat(data["unlocked_at"]) if data.get("unlocked_at") else datetime.now(),
            notified=data.get("notified", False)
        )


@dataclass
class CompanionNotification:
    """虚拟共走通知数据模型"""
    elder_id: str
    child_id: str
    notification_type: str
    message: str
    item_name: Optional[str] = None
    id: Optional[int] = None
    read: bool = False
    created_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "id": self.id,
            "elder_id": self.elder_id,
            "child_id": self.child_id,
            "notification_type": self.notification_type,
            "item_name": self.item_name,
            "message": self.message,
            "read": self.read,
            "created_at": self.created_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "CompanionNotification":
        """从字典创建对象"""
        return cls(
            id=data.get("id"),
            elder_id=data.get("elder_id", ""),
            child_id=data.get("child_id", ""),
            notification_type=data.get("notification_type", ""),
            item_name=data.get("item_name"),
            message=data.get("message", ""),
            read=data.get("read", False),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now()
        )


@dataclass
class WeeklyStats:
    """周统计数据模型"""
    week_start: str
    week_end: str
    daily_goal: int
    daily_records: List[Dict[str, Any]]
    total_steps: int
    avg_steps: int
    achieved_days: int
    total_days: int
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "week_start": self.week_start,
            "week_end": self.week_end,
            "daily_goal": self.daily_goal,
            "daily_records": self.daily_records,
            "summary": {
                "total_steps": self.total_steps,
                "avg_steps": self.avg_steps,
                "achieved_days": self.achieved_days,
                "total_days": self.total_days
            }
        }
