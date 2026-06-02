from pydantic import BaseModel
from typing import List, Optional
from enum import Enum

class TaskStatus(str, Enum):
    pending = "pending"
    processing = "processing"
    completed = "completed"
    failed = "failed"

class VideoAnalysisResult(BaseModel):
    stepLength: float
    stepFrequency: float
    stepWidth: float
    symmetry: float
    armSwing: float
    gaitCycle: float
    abnormalities: List[str]
    riskScore: int
    suggestions: List[str]
    timestamp: int

class VideoAnalysisTask(BaseModel):
    task_id: str
    elder_id: str
    video_path: str
    status: TaskStatus
    result: Optional[VideoAnalysisResult] = None
    error_message: Optional[str] = None
    created_at: int
    completed_at: Optional[int] = None

class VideoUploadResponse(BaseModel):
    task_id: str
    message: str

class TaskStatusResponse(BaseModel):
    task_id: str
    status: TaskStatus
    result: Optional[VideoAnalysisResult] = None
    error_message: Optional[str] = None
    created_at: int
    completed_at: Optional[int] = None

class SensorData(BaseModel):
    timestamp: int
    accelerometerX: float
    accelerometerY: float
    accelerometerZ: float
    gyroscopeX: float
    gyroscopeY: float
    gyroscopeZ: float

class GaitData(BaseModel):
    elder_id: str
    sensor_data: List[SensorData]

class GaitAnalysisResponse(BaseModel):
    stepLength: float
    stepFrequency: float
    symmetry: float
    armSwing: float
    abnormalities: List[str]
    riskScore: int
    timestamp: int

class VoiceData(BaseModel):
    elder_id: str
    audio_url: str
    transcript: Optional[str] = None

class VoiceAnalysisResponse(BaseModel):
    logicScore: int
    emotion: str
    hesitationRatio: float
    repetitionRatio: float
    suggestions: List[str]
    timestamp: int

class MemoryGameData(BaseModel):
    elder_id: str
    total_time_ms: int
    wrong_attempts: int
    pairs_matched: int
    timestamp: int

class ReactionGameData(BaseModel):
    elder_id: str
    reaction_times_ms: List[int]
    avg_reaction_time_ms: int
    premature_count: int
    valid_attempts: int
    timestamp: int

class GameAnalysisResponse(BaseModel):
    score: int
    level: str
    suggestions: List[str]
    timestamp: int

class HealthStatusResponse(BaseModel):
    elder_id: str
    riskScore: int
    gaitStatus: str
    cognitionStatus: str
    voiceStatus: str
    lastUpdated: int