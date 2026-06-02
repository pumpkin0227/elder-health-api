"""
虚拟共走伙伴 - API路由
定义所有API端点
"""
from fastapi import APIRouter, HTTPException, Depends
from typing import List
from app.services.companion_service import CompanionService
from app.schemas.companion import (
    UserStatusResponse, UpdateStepsRequest, UpdateStepsResponse,
    ManualRecordRequest, ManualRecordResponse, CharacterListResponse,
    SceneListResponse, SelectCharacterRequest, SelectCharacterResponse,
    SelectSceneRequest, SelectSceneResponse, SetDailyGoalRequest,
    SetDailyGoalResponse, WeeklyStatsResponse, SyncRequest, SyncResponse,
    ChildTodayResponse, NotificationListResponse, UnlockNotificationRequest,
    UnlockNotificationResponse
)

router = APIRouter()
service = CompanionService()


@router.get("/status/{user_id}", response_model=UserStatusResponse)
async def get_user_status(user_id: str):
    """获取用户状态"""
    try:
        status = service.get_user_status(user_id)
        return status
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/update-steps", response_model=UpdateStepsResponse)
async def update_steps(request: UpdateStepsRequest):
    """更新步数"""
    try:
        success, today_steps, total_steps, achieved, new_unlocks = service.update_steps(
            request.user_id, request.steps
        )
        
        return UpdateStepsResponse(
            success=success,
            today_steps=today_steps,
            total_steps=total_steps,
            achieved=achieved,
            new_unlocks=new_unlocks
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/manual-record", response_model=ManualRecordResponse)
async def manual_record(request: ManualRecordRequest):
    """手动记录步行（第一阶段使用）"""
    try:
        success, today_steps, total_steps, achieved, new_unlocks = service.manual_record(
            request.user_id, request.steps, request.duration,
            request.character, request.scene
        )
        
        return ManualRecordResponse(
            success=success,
            record_id=0,
            today_steps=today_steps,
            total_steps=total_steps,
            achieved=achieved,
            new_unlocks=new_unlocks
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/characters", response_model=CharacterListResponse)
async def get_characters(user_id: str):
    """获取所有角色列表"""
    try:
        result = service.get_characters(user_id)
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/select-character", response_model=SelectCharacterResponse)
async def select_character(request: SelectCharacterRequest):
    """选择当前角色"""
    try:
        success, character = service.select_character(
            request.user_id, request.character_id
        )
        
        if not success:
            raise HTTPException(status_code=400, detail=character)
        
        return SelectCharacterResponse(
            success=success,
            current_character=character
        )
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/scenes")
async def get_scenes(user_id: str):
    """获取所有场景列表"""
    try:
        scenes = service.get_scenes(user_id)
        return {"scenes": scenes}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/select-scene", response_model=SelectSceneResponse)
async def select_scene(request: SelectSceneRequest):
    """选择当前场景"""
    try:
        success, scene = service.select_scene(
            request.user_id, request.scene_id
        )
        
        if not success:
            raise HTTPException(status_code=400, detail=scene)
        
        return SelectSceneResponse(
            success=success,
            current_scene=scene
        )
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/daily-goal", response_model=SetDailyGoalResponse)
async def set_daily_goal(request: SetDailyGoalRequest):
    """设置每日目标"""
    try:
        success, goal = service.set_daily_goal(
            request.user_id, request.goal
        )
        
        if not success:
            raise HTTPException(status_code=400, detail="设置失败")
        
        return SetDailyGoalResponse(
            success=success,
            daily_goal=goal
        )
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/weekly-stats/{user_id}", response_model=WeeklyStatsResponse)
async def get_weekly_stats(user_id: str):
    """获取周统计数据"""
    try:
        stats = service.get_weekly_stats(user_id)
        return stats
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/sync", response_model=SyncResponse)
async def sync_data(request: SyncRequest):
    """同步数据"""
    try:
        result = service.sync_data(
            request.user_id, request.today_steps, request.total_steps,
            request.current_character, request.current_scene
        )
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/unlock-notification", response_model=UnlockNotificationResponse)
async def create_unlock_notification(request: UnlockNotificationRequest):
    """创建解锁通知"""
    try:
        notification_id = service.create_unlock_notification(
            request.user_id, request.child_id, request.type,
            request.item_id, request.item_name, request.total_steps
        )
        
        return UnlockNotificationResponse(
            success=True,
            notification_id=notification_id
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


child_router = APIRouter()


@child_router.get("/today")
async def get_child_today(child_id: str, elder_id: str):
    """获取子女端今日数据"""
    try:
        data = service.get_child_today(child_id, elder_id)
        
        if not data:
            raise HTTPException(status_code=404, detail="未找到数据")
        
        return data
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@child_router.get("/weekly/{elder_id}")
async def get_child_weekly(child_id: str, elder_id: str):
    """获取子女端周统计"""
    try:
        stats = service.get_weekly_stats(elder_id)
        return stats
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@child_router.get("/notifications")
async def get_notifications(child_id: str, limit: int = 10, offset: int = 0):
    """获取通知列表"""
    try:
        result = service.get_child_notifications(child_id, limit, offset)
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@child_router.put("/notifications/{notification_id}/read")
async def mark_notification_read(notification_id: int):
    """标记通知已读"""
    try:
        success = service.mark_notification_read(notification_id)
        
        if not success:
            raise HTTPException(status_code=404, detail="通知不存在")
        
        return {"success": True}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/encourage")
async def send_encouragement(user_id: str, message: str = "加油！今天也要坚持散步哦 💪"):
    """子女给老人发送鼓励消息"""
    try:
        result = service.send_encouragement(user_id, message)
        return {"status": "ok", "message": "鼓励已发送"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/encouragements/{user_id}")
async def get_encouragements(user_id: str):
    """老人获取未读的鼓励消息"""
    try:
        messages = service.get_encouragements(user_id)
        return messages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/unlocks/{user_id}")
async def get_unlocks(user_id: str):
    """获取已解锁的角色"""
    try:
        unlocks = service.get_unlocks(user_id)
        return unlocks
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/unlock")
async def record_unlock(user_id: str, character_id: str, unlock_steps: int):
    """记录角色解锁"""
    try:
        success = service.record_unlock(user_id, character_id, unlock_steps)
        return {"status": "ok"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
