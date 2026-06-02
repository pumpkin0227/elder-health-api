"""
风险标记引擎
根据回答内容和思考时间自动识别风险
"""
from typing import List, Optional
from ..models import RiskRule
from ..dao import RiskRuleDAO


class RiskEngine:
    """风险标记引擎"""
    
    def __init__(self):
        self.rules = self._load_rules()
    
    def _load_rules(self) -> List[RiskRule]:
        """加载风险规则"""
        try:
            return RiskRuleDAO.get_all_rules()
        except:
            # 如果数据库没有规则，返回默认规则
            return self._get_default_rules()
    
    def _get_default_rules(self) -> List[RiskRule]:
        """获取默认风险规则"""
        default_rules = [
            RiskRule(keyword="头晕", risk_type="fall_risk", severity="medium", description="老人主诉头晕"),
            RiskRule(keyword="眩晕", risk_type="fall_risk", severity="medium", description="老人主诉眩晕"),
            RiskRule(keyword="腿软", risk_type="fall_risk", severity="medium", description="老人主诉腿软"),
            RiskRule(keyword="站不稳", risk_type="fall_risk", severity="high", description="老人主诉站不稳"),
            RiskRule(keyword="摔倒", risk_type="fall_risk", severity="high", description="老人摔倒过"),
            RiskRule(keyword="不知道", risk_type="cognitive_risk", severity="medium", description="老人回答不知道"),
            RiskRule(keyword="不清楚", risk_type="cognitive_risk", severity="medium", description="老人回答不清楚"),
            RiskRule(keyword="忘记", risk_type="cognitive_risk", severity="medium", description="老人忘记事情"),
            RiskRule(keyword="恶心", risk_type="medication_risk", severity="medium", description="老人恶心"),
            RiskRule(keyword="呕吐", risk_type="medication_risk", severity="medium", description="老人呕吐"),
            RiskRule(keyword="皮疹", risk_type="medication_risk", severity="medium", description="老人皮疹"),
            RiskRule(keyword="胸痛", risk_type="emergency", severity="high", description="老人胸痛"),
            RiskRule(keyword="呼吸困难", risk_type="emergency", severity="high", description="老人呼吸困难"),
            RiskRule(keyword="晕倒", risk_type="emergency", severity="high", description="老人晕倒"),
            RiskRule(keyword="昏迷", risk_type="emergency", severity="high", description="老人昏迷"),
        ]
        return default_rules
    
    def analyze_answer(self, answer: str, thinking_time: Optional[float] = None) -> List[str]:
        """
        分析回答，识别风险
        
        Args:
            answer: 用户回答
            thinking_time: 思考时间（秒）
            
        Returns:
            风险标记列表
        """
        risks = []
        answer_lower = answer.lower()
        
        # 检查关键词匹配
        for rule in self.rules:
            if not rule.is_active:
                continue
            if rule.keyword.lower() in answer_lower:
                if rule.risk_type not in risks:
                    risks.append(rule.risk_type)
        
        # 检查思考时间（认知风险）
        if thinking_time is not None and thinking_time > 3.0:
            if "cognitive_risk" not in risks:
                risks.append("cognitive_risk")
        
        return risks
    
    def get_severity(self, risk_type: str) -> str:
        """获取风险类型的严重程度"""
        for rule in self.rules:
            if rule.risk_type == risk_type and rule.is_active:
                return rule.severity
        return "medium"
    
    def get_risk_description(self, risk_type: str) -> str:
        """获取风险描述"""
        descriptions = {
            "fall_risk": "有跌倒风险，请特别注意，建议家人多加关注",
            "cognitive_risk": "可能存在认知功能下降，建议定期检查",
            "medication_risk": "可能存在药物副作用，建议咨询医生",
            "emergency": "紧急情况！请立即就医或联系家人"
        }
        return descriptions.get(risk_type, "请咨询医生")
