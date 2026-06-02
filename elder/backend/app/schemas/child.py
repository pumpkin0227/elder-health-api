from pydantic import BaseModel
from typing import List, Optional

class AlertItem(BaseModel):
    id: str
    type: str
    message: str
    time: str
    elderName: str
    level: str

class AlertsResponse(BaseModel):
    alerts: List[AlertItem]
    total: int

class GaitDetails(BaseModel):
    stepLength: float
    stepFrequency: float
    symmetry: float
    armSwing: float

class CognitionDetails(BaseModel):
    memoryScore: int
    reactionTime: int

class VoiceDetails(BaseModel):
    logicScore: int
    emotion: str

class ReportResponse(BaseModel):
    elder_id: str
    riskScore: int
    gaitScore: int
    cognitionScore: int
    voiceScore: int
    gaitDetails: GaitDetails
    cognitionDetails: CognitionDetails
    voiceDetails: VoiceDetails
    suggestions: List[str]
    reportType: str
    generatedAt: int

class ElderItem(BaseModel):
    id: str
    name: str
    age: int
    avatar: Optional[str] = None
    isDefault: bool

class EldersResponse(BaseModel):
    elders: List[ElderItem]
    total: int

class BindElderRequest(BaseModel):
    child_id: str
    elder_name: str
    elder_age: int
    elder_relation: str

class BindElderResponse(BaseModel):
    success: bool
    elder_id: str
    message: str

class SettingsRequest(BaseModel):
    alertSettings: dict
    notificationSettings: dict

class SettingsResponse(BaseModel):
    success: bool
    message: str