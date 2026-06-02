from app.schemas import child as child_schemas
import time

# 模拟预警服务
def get_alerts(child_id: str) -> child_schemas.AlertsResponse:
    """获取预警信息"""
    # 模拟预警数据
    alerts = [
        child_schemas.AlertItem(
            id="alert001",
            type="语音异常",
            message="母亲的语音逻辑得分连续3天下降，建议关注。最近一次得分：65分，比上周下降15%。",
            time="2026-04-20 14:30",
            elderName="母亲",
            level="medium"
        ),
        child_schemas.AlertItem(
            id="alert002",
            type="步态异常",
            message="父亲的步幅对称性异常，可能与平衡能力下降相关。左膝摆动幅度比右膝小22%。",
            time="2026-04-19 09:15",
            elderName="父亲",
            level="high"
        ),
        child_schemas.AlertItem(
            id="alert003",
            type="认知下降",
            message="母亲的记忆配对游戏得分下降，完成时间比上周增加12%。",
            time="2026-04-18 16:45",
            elderName="母亲",
            level="medium"
        ),
        child_schemas.AlertItem(
            id="alert004",
            type="步态异常",
            message="父亲的步频偏低，可能与疲劳或身体不适有关。",
            time="2026-04-17 10:20",
            elderName="父亲",
            level="low"
        )
    ]
    
    return child_schemas.AlertsResponse(
        alerts=alerts,
        total=len(alerts)
    )