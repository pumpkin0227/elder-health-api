"""
虚拟共走伙伴 - Pydantic Schemas
定义API请求和响应的数据结构
"""
from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any
from datetime import datetime


class CharacterBase(BaseModel):
    """角色基础信息"""
    character_id: str
    name: str
    emoji: str
    unlock_steps: int
    effect: Optional[str] = None
    description: Optional[str] = None


class CharacterResponse(CharacterBase):
    """角色响应"""
    unlocked: bool = False
    unlocked_at: Optional[str] = None


class CharacterListResponse(BaseModel):
    """角色列表响应"""
    total_steps: int
    characters: List[CharacterResponse]


class SceneBase(BaseModel):
    """场景基础信息"""
    scene_id: str
    name: str
    css_class: str
    unlock_steps: int
    description: Optional[str] = None


class SceneResponse(SceneBase):
    """场景响应"""
    unlocked: bool = False


class SceneListResponse(BaseModel):
    """场景列表响应"""
    scenes: List[SceneResponse]


class UserStatusResponse(BaseModel):
    """用户状态响应"""
    user_id: str
    current_character: str
    current_character_name: str
    current_character_emoji: str
    current_scene: str
    current_scene_name: str
    today_steps: int
    total_steps: int
    daily_goal: int
    progress: float
    achieved: bool
    consecutive_days: int
    unlocked_characters: List[str]
    unlocked_scenes: List[str]


class UpdateStepsRequest(BaseModel):
    """更新步数请求"""
    user_id: str
    steps: int = Field(..., ge=0, le=99999)
    duration: Optional[int] = 0


class UpdateStepsResponse(BaseModel):
    """更新步数响应"""
    success: bool
    today_steps: int
    total_steps: int
    achieved: bool
    new_unlocks: List[str] = []


class ManualRecordRequest(BaseModel):
    """手动记录请求"""
    user_id: str
    steps: int = Field(..., ge=0, le=99999)
    duration: Optional[int] = 0
    character: Optional[str] = "duck"
    scene: Optional[str] = "living-room"


class ManualRecordResponse(BaseModel):
    """手动记录响应"""
    success: bool
    record_id: int
    today_steps: int
    total_steps: int
    achieved: bool
    new_unlocks: List[str] = []


class SelectCharacterRequest(BaseModel):
    """选择角色请求"""
    user_id: str
    character_id: str


class SelectCharacterResponse(BaseModel):
    """选择角色响应"""
    success: bool
    current_character: str


class SelectSceneRequest(BaseModel):
    """选择场景请求"""
    user_id: str
    scene_id: str


class SelectSceneResponse(BaseModel):
    """选择场景响应"""
    success: bool
    current_scene: str


class SetDailyGoalRequest(BaseModel):
    """设置每日目标请求"""
    user_id: str
    goal: int = Field(..., ge=1000, le=10000)


class SetDailyGoalResponse(BaseModel):
    """设置每日目标响应"""
    success: bool
    daily_goal: int


class DailyRecord(BaseModel):
    """单日记录"""
    date: str
    day: str
    steps: int
    achieved: bool


class WeeklyStatsResponse(BaseModel):
    """周统计数据响应"""
    week_start: str
    week_end: str
    daily_goal: int
    daily_records: List[DailyRecord]
    summary: Dict[str, Any]


class NotificationResponse(BaseModel):
    """通知响应"""
    id: int
    elder_id: str
    child_id: str
    notification_type: str
    item_name: Optional[str]
    message: str
    read: bool
    created_at: str


class NotificationListResponse(BaseModel):
    """通知列表响应"""
    total: int
    notifications: List[NotificationResponse]


class UnlockNotificationRequest(BaseModel):
    """解锁通知请求"""
    user_id: str
    child_id: str
    type: str
    item_id: str
    item_name: str
    total_steps: int


class UnlockNotificationResponse(BaseModel):
    """解锁通知响应"""
    success: bool
    notification_id: int


class ChildTodayResponse(BaseModel):
    """子女端今日数据响应"""
    elder_name: str
    date: str
    today_steps: int
    daily_goal: int
    progress: float
    current_character: Dict[str, str]
    current_scene: Dict[str, str]
    achieved: bool


class SyncRequest(BaseModel):
    """同步请求"""
    user_id: str
    today_steps: int
    total_steps: int
    current_character: str
    current_scene: str
    timestamp: Optional[int] = None


class SyncResponse(BaseModel):
    """同步响应"""
    success: bool
    sync_id: str
    synced_at: str
