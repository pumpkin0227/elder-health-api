from app.schemas import elder as elder_schemas
import time

# 模拟游戏分析服务
def analyze_memory_game(data: elder_schemas.MemoryGameData) -> elder_schemas.GameAnalysisResponse:
    """分析记忆配对游戏数据"""
    # 计算得分
    total_pairs = 6  # 3x4网格
    accuracy = data.pairs_matched / total_pairs
    average_time_per_pair = data.total_time_ms / data.pairs_matched if data.pairs_matched > 0 else 0
    
    # 计算综合得分
    score = int((accuracy * 100) - (average_time_per_pair / 100))
    score = max(0, min(100, score))
    
    # 确定等级
    if score >= 80:
        level = "优秀"
    elif score >= 60:
        level = "良好"
    elif score >= 40:
        level = "一般"
    else:
        level = "需加强"
    
    # 生成建议
    suggestions = []
    if score < 60:
        suggestions.append("建议每天进行10分钟记忆训练")
    if average_time_per_pair > 5000:
        suggestions.append("建议提高反应速度")
    
    return elder_schemas.GameAnalysisResponse(
        score=score,
        level=level,
        suggestions=suggestions,
        timestamp=int(time.time() * 1000)
    )

def analyze_reaction_game(data: elder_schemas.ReactionGameData) -> elder_schemas.GameAnalysisResponse:
    """分析反应测试游戏数据"""
    # 计算得分
    avg_reaction_time = data.avg_reaction_time_ms
    
    # 计算综合得分
    if avg_reaction_time < 400:
        score = 90
    elif avg_reaction_time < 600:
        score = 75
    elif avg_reaction_time < 800:
        score = 60
    else:
        score = 40
    
    # 确定等级
    if score >= 80:
        level = "优秀"
    elif score >= 60:
        level = "良好"
    elif score >= 40:
        level = "一般"
    else:
        level = "需加强"
    
    # 生成建议
    suggestions = []
    if score < 60:
        suggestions.append("建议进行反应速度训练")
    if data.premature_count > 2:
        suggestions.append("建议保持耐心，等待信号")
    
    return elder_schemas.GameAnalysisResponse(
        score=score,
        level=level,
        suggestions=suggestions,
        timestamp=int(time.time() * 1000)
    )