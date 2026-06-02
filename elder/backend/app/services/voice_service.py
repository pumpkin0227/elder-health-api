from app.schemas import elder as elder_schemas
import time

# 模拟语音分析服务
def analyze_voice(data: elder_schemas.VoiceData) -> elder_schemas.VoiceAnalysisResponse:
    """分析语音数据"""
    # 模拟分析过程
    time.sleep(1)  # 模拟处理时间
    
    # 生成分析结果
    logic_score = 65 + (len(data.transcript) if data.transcript else 0) * 0.1
    emotion = "积极"
    hesitation_ratio = 0.1
    repetition_ratio = 0.05
    
    # 生成建议
    suggestions = []
    if logic_score < 70:
        suggestions.append("建议多进行语言表达练习")
    if hesitation_ratio > 0.15:
        suggestions.append("建议放慢语速，清晰表达")
    
    return elder_schemas.VoiceAnalysisResponse(
        logicScore=int(logic_score),
        emotion=emotion,
        hesitationRatio=hesitation_ratio,
        repetitionRatio=repetition_ratio,
        suggestions=suggestions,
        timestamp=int(time.time() * 1000)
    )