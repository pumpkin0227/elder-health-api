from fastapi import APIRouter, Depends, HTTPException
from app.schemas import child as child_schemas
from app.services import alert_service, report_service, user_service
from datetime import datetime
import uuid

router = APIRouter()

@router.get("/alerts/{child_id}", response_model=child_schemas.AlertsResponse)
def get_alerts(child_id: str):
    """获取预警信息"""
    try:
        alerts = alert_service.get_alerts(child_id)
        return alerts
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/fall-alerts/{child_id}", response_model=child_schemas.FallAlertsResponse)
def get_fall_alerts(child_id: str):
    """获取跌落预警列表（仅子女端）"""
    try:
        mock_alerts = [
            child_schemas.FallAlertItem(
                id=str(uuid.uuid4()),
                elder_id="elder_001",
                elder_name="父亲",
                fall_time="10分钟前",
                location="客厅",
                severity="high",
                status="new",
                handled=False,
                created_at=datetime.now()
            )
        ]
        
        return child_schemas.FallAlertsResponse(
            alerts=mock_alerts,
            total=len(mock_alerts),
            has_new=len(mock_alerts) > 0
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/fall-alerts/handle", response_model=child_schemas.FallAlertHandleResponse)
def handle_fall_alert(data: child_schemas.FallAlertHandleRequest):
    """处理跌落预警"""
    try:
        return child_schemas.FallAlertHandleResponse(
            success=True,
            message=f"跌落预警已标记为{data.action}"
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/reports/{elder_id}", response_model=child_schemas.ReportResponse)
def get_report(elder_id: str, report_type: str = "weekly"):
    """获取健康报告"""
    try:
        report = report_service.get_report(elder_id, report_type)
        return report
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/elders/{child_id}", response_model=child_schemas.EldersResponse)
def get_elders(child_id: str):
    """获取绑定的老人列表"""
    try:
        elders = user_service.get_elders(child_id)
        return elders
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/elders/bind", response_model=child_schemas.BindElderResponse)
def bind_elder(data: child_schemas.BindElderRequest):
    """绑定老人"""
    try:
        result = user_service.bind_elder(data)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.put("/settings/{child_id}", response_model=child_schemas.SettingsResponse)
def update_settings(child_id: str, data: child_schemas.SettingsRequest):
    """更新设置"""
    try:
        result = user_service.update_settings(child_id, data)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/voice-messages/{child_id}", response_model=child_schemas.VoiceMessagesResponse)
def get_voice_messages(child_id: str, elder_id: str = None):
    """获取语音留言列表"""
    try:
        mock_messages = [
            child_schemas.VoiceMessageItem(
                id=str(uuid.uuid4()),
                child_id=child_id,
                elder_id="elder_001",
                audio_url="/uploads/voice/msg_001.mp3",
                duration=30,
                message_type="greeting",
                created_at=datetime.now(),
                played=False
            )
        ]
        
        if elder_id:
            mock_messages = [m for m in mock_messages if m.elder_id == elder_id]
        
        return child_schemas.VoiceMessagesResponse(
            messages=mock_messages,
            total=len(mock_messages)
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/voice-messages", response_model=child_schemas.VoiceMessageCreateResponse)
def create_voice_message(data: child_schemas.VoiceMessageCreateRequest):
    """创建语音留言（发送给老人）"""
    try:
        message_id = str(uuid.uuid4())
        return child_schemas.VoiceMessageCreateResponse(
            success=True,
            message_id=message_id,
            message="语音留言已发送给老人"
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/checkin", response_model=child_schemas.CheckInCreateResponse)
def create_checkin(data: child_schemas.CheckInCreateRequest):
    """创建健康打卡"""
    try:
        checkin_id = str(uuid.uuid4())
        return child_schemas.CheckInCreateResponse(
            success=True,
            check_in_id=checkin_id,
            message="健康打卡成功"
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/checkins/{child_id}", response_model=child_schemas.CheckInsResponse)
def get_checkins(child_id: str, elder_id: str = None):
    """获取打卡记录"""
    try:
        mock_checkins = [
            child_schemas.CheckInItem(
                id=str(uuid.uuid4()),
                child_id=child_id,
                elder_id="elder_001",
                check_in_date="2026-06-02",
                health_status="良好",
                notes="今天父亲状态不错",
                created_at=datetime.now()
            )
        ]
        
        if elder_id:
            mock_checkins = [c for c in mock_checkins if c.elder_id == elder_id]
        
        return child_schemas.CheckInsResponse(
            check_ins=mock_checkins,
            total=len(mock_checkins),
            streak=3
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/notification-settings/{child_id}", response_model=child_schemas.NotificationSettingsResponse)
def get_notification_settings(child_id: str):
    """获取通知设置"""
    try:
        settings = [
            child_schemas.NotificationSettingItem(
                alert_type="fall_alert",
                enabled=True,
                quiet_hours_start="22:00",
                quiet_hours_end="07:00",
                push_enabled=True
            ),
            child_schemas.NotificationSettingItem(
                alert_type="gait_alert",
                enabled=True,
                quiet_hours_start="22:00",
                quiet_hours_end="07:00",
                push_enabled=True
            ),
            child_schemas.NotificationSettingItem(
                alert_type="voice_alert",
                enabled=True,
                quiet_hours_start="22:00",
                quiet_hours_end="07:00",
                push_enabled=True
            )
        ]
        
        return child_schemas.NotificationSettingsResponse(
            settings=settings,
            quiet_hours_enabled=True
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.put("/notification-settings/{child_id}", response_model=child_schemas.SettingsResponse)
def update_notification_settings(child_id: str, data: child_schemas.NotificationSettingsUpdateRequest):
    """更新通知设置"""
    try:
        return child_schemas.SettingsResponse(
            success=True,
            message="通知设置已更新"
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.get("/alert-suggestions/{child_id}", response_model=child_schemas.AlertSuggestionsResponse)
def get_alert_suggestions(child_id: str):
    """获取预警建议（智能预警助手）"""
    try:
        mock_suggestions = [
            child_schemas.AlertSuggestionItem(
                id=str(uuid.uuid4()),
                elder_id="elder_001",
                elder_name="父亲",
                suggestion_type="gait",
                title="步态训练建议",
                content="根据最近步态数据分析，建议每天进行30分钟的平衡训练，如太极步练习。",
                priority="medium",
                created_at=datetime.now(),
                read=False
            ),
            child_schemas.AlertSuggestionItem(
                id=str(uuid.uuid4()),
                elder_id="elder_001",
                elder_name="父亲",
                suggestion_type="voice",
                title="语音交流提醒",
                content="父亲最近语音逻辑得分有所下降，建议增加日常交流时间和语音训练。",
                priority="low",
                created_at=datetime.now(),
                read=True
            )
        ]
        
        return child_schemas.AlertSuggestionsResponse(
            suggestions=mock_suggestions,
            total=len(mock_suggestions)
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

@router.post("/export-report", response_model=child_schemas.ExportReportResponse)
def export_report(data: child_schemas.ExportReportRequest):
    """导出健康报告"""
    try:
        return child_schemas.ExportReportResponse(
            success=True,
            download_url=f"/uploads/reports/{data.elder_id}_{data.report_type}_{datetime.now().strftime('%Y%m%d')}.pdf",
            expires_in=3600
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))
