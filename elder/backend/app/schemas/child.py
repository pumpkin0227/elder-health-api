from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime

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

class FallAlertItem(BaseModel):
    id: str
    elder_id: str
    elder_name: str
    fall_time: str
    location: Optional[str] = None
    severity: str
    status: str
    handled: bool
    created_at: datetime

class FallAlertsResponse(BaseModel):
    alerts: List[FallAlertItem]
    total: int
    has_new: bool

class FallAlertHandleRequest(BaseModel):
    alert_id: str
    action: str
    notes: Optional[str] = None

class FallAlertHandleResponse(BaseModel):
    success: bool
    message: str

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

class VoiceMessageItem(BaseModel):
    id: str
    child_id: str
    elder_id: str
    audio_url: str
    duration: int
    message_type: str
    created_at: datetime
    played: bool

class VoiceMessageCreateRequest(BaseModel):
    elder_id: str
    audio_url: str
    duration: int
    message_type: str

class VoiceMessageCreateResponse(BaseModel):
    success: bool
    message_id: str
    message: str

class VoiceMessagesResponse(BaseModel):
    messages: List[VoiceMessageItem]
    total: int

class CheckInItem(BaseModel):
    id: str
    child_id: str
    elder_id: str
    check_in_date: str
    health_status: str
    notes: Optional[str] = None
    created_at: datetime

class CheckInCreateRequest(BaseModel):
    elder_id: str
    health_status: str
    notes: Optional[str] = None

class CheckInCreateResponse(BaseModel):
    success: bool
    check_in_id: str
    message: str

class CheckInsResponse(BaseModel):
    check_ins: List[CheckInItem]
    total: int
    streak: int

class NotificationSettingItem(BaseModel):
    alert_type: str
    enabled: bool
    quiet_hours_start: Optional[str] = None
    quiet_hours_end: Optional[str] = None
    push_enabled: bool

class NotificationSettingsResponse(BaseModel):
    settings: List[NotificationSettingItem]
    quiet_hours_enabled: bool

class NotificationSettingsUpdateRequest(BaseModel):
    alert_type: str
    enabled: bool
    quiet_hours_start: Optional[str] = None
    quiet_hours_end: Optional[str] = None
    push_enabled: bool

class AlertSuggestionItem(BaseModel):
    id: str
    elder_id: str
    elder_name: str
    suggestion_type: str
    title: str
    content: str
    priority: str
    created_at: datetime
    read: bool

class AlertSuggestionsResponse(BaseModel):
    suggestions: List[AlertSuggestionItem]
    total: int

class ExportReportRequest(BaseModel):
    elder_id: str
    report_type: str
    start_date: Optional[str] = None
    end_date: Optional[str] = None

class ExportReportResponse(BaseModel):
    success: bool
    download_url: str
    expires_in: int
