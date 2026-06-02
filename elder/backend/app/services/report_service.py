from app.schemas import child as child_schemas
import time

# 模拟报告服务
def get_report(elder_id: str, report_type: str = "weekly") -> child_schemas.ReportResponse:
    """获取健康报告"""
    # 模拟报告数据
    return child_schemas.ReportResponse(
        elder_id=elder_id,
        riskScore=55,
        gaitScore=65,
        cognitionScore=70,
        voiceScore=60,
        gaitDetails=child_schemas.GaitDetails(
            stepLength=75.5,
            stepFrequency=85,
            symmetry=88,
            armSwing=45
        ),
        cognitionDetails=child_schemas.CognitionDetails(
            memoryScore=75,
            reactionTime=550
        ),
        voiceDetails=child_schemas.VoiceDetails(
            logicScore=65,
            emotion="积极"
        ),
        suggestions=[
            "建议增加日常步行锻炼，每天至少30分钟",
            "鼓励老人进行认知训练游戏，每周3-5次",
            "多与老人交流，关注其情绪变化",
            "定期带老人进行体检，监测健康状况"
        ],
        reportType=report_type,
        generatedAt=int(time.time() * 1000)
    )