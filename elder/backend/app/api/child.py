from fastapi import APIRouter, Depends, HTTPException
from app.schemas import child as child_schemas
from app.services import alert_service, report_service, user_service

router = APIRouter()

@router.get("/alerts/{child_id}", response_model=child_schemas.AlertsResponse)
def get_alerts(child_id: str):
    """获取预警信息"""
    try:
        alerts = alert_service.get_alerts(child_id)
        return alerts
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