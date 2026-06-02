from fastapi import APIRouter, Depends, HTTPException, File, UploadFile
from app.schemas import elder as elder_schemas
from app.services import gait_service, voice_service, game_service
from typing import List

router = APIRouter()

@router.post("/gait/video/upload", response_model=elder_schemas.VideoUploadResponse)
async def upload_video(elder_id: str, file: UploadFile = File(...)):
    """上传步态分析视频"""
    try:
        result = await gait_service.upload_video(elder_id, file)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/gait/task/{task_id}", response_model=elder_schemas.TaskStatusResponse)
def get_task_status(task_id: str):
    """查询视频分析任务状态"""
    try:
        result = gait_service.get_task_status(task_id)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/gait/reports/{elder_id}", response_model=List[elder_schemas.VideoAnalysisResult])
def get_gait_reports(elder_id: str, page: int = 0, limit: int = 10):
    """获取步态分析报告列表"""
    try:
        result = gait_service.get_gait_reports(elder_id, page, limit)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/gait/analyze", response_model=elder_schemas.GaitAnalysisResponse)
def analyze_gait(data: elder_schemas.GaitData):
    """分析步态数据"""
    try:
        result = gait_service.analyze_gait(data)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/voice/analyze", response_model=elder_schemas.VoiceAnalysisResponse)
def analyze_voice(data: elder_schemas.VoiceData):
    """分析语音数据"""
    try:
        result = voice_service.analyze_voice(data)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/game/memory", response_model=elder_schemas.GameAnalysisResponse)
def analyze_memory_game(data: elder_schemas.MemoryGameData):
    """分析记忆配对游戏数据"""
    try:
        result = game_service.analyze_memory_game(data)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/game/reaction", response_model=elder_schemas.GameAnalysisResponse)
def analyze_reaction_game(data: elder_schemas.ReactionGameData):
    """分析反应测试游戏数据"""
    try:
        result = game_service.analyze_reaction_game(data)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/health/{elder_id}", response_model=elder_schemas.HealthStatusResponse)
def get_health_status(elder_id: str):
    """获取老人健康状态"""
    try:
        status = gait_service.get_health_status(elder_id)
        return status
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))